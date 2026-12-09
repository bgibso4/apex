import Foundation
import OSLog
import Observation
import Training

/// The Backup page, pushed from Settings' Backup row (Ben's pick B, 2026-12-08; "Make a copy now" placed as option
/// 1): a status card, then every copy, each opening its own page. The card says the last copy, or the last failure
/// in its grey line's place, or after a restore which copy came back, with Undo restore beside Make a copy now.
@Observable public final class BackupModel {
    /// What the status card says.
    public struct Card: Equatable, Sendable {
        /// "Last copy" or "Restored".
        public let heading: String
        /// "Today, 7:42 PM", "No copy yet" or "The copy from Sun, Dec 6".
        public let title: String
        /// The grey line, or the failure in its place.
        public let line: String
        /// The line is the last try's failure: brighter, with a dot.
        public let isFailure: Bool
        /// "Make a copy now", or "Try again" after a failure.
        public let copyButton: String
        /// After a restore: Undo restore beside Make a copy now.
        public let offersUndo: Bool
    }

    /// One copy's row.
    public struct Row: Identifiable, Equatable, Sendable {
        public let copy: BackupCopy
        public let moment: String
        public let size: String
        public var id: String { copy.name }
    }

    /// What the card's buttons are doing: each shows the system's spinner in place of its words.
    public enum Work: Equatable, Sendable {
        case copying, undoing
    }

    public private(set) var status: BackupStatus
    private(set) var canUndo: Bool
    /// The copies, newest first; nil until the first read.
    public private(set) var copies: Loaded<[Row]>?
    public private(set) var work: Work?
    /// Undo restore's dialog, until it is answered.
    public var asksUndo = false
    /// A copy or an undo that failed or was refused, for the alert.
    public var failure: StorageFailure?
    public private(set) var failureTitle = ""

    /// A copy's row was tapped: Home pushes its page.
    var openCopy: (BackupCopyModel) -> Void = { _ in }
    /// A copy was restored: Home takes its page away, back to this one.
    var closeCopy: (BackupCopyModel) -> Void = { _ in }

    private let backups: any BackupLibrary
    private let isWorkoutOpen: () -> Bool
    private let now: () -> Date
    private let zone: () -> TimeZone
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(
        backups: any BackupLibrary,
        isWorkoutOpen: @escaping () -> Bool,
        now: @escaping () -> Date,
        zone: @escaping () -> TimeZone
    ) {
        self.backups = backups
        self.isWorkoutOpen = isWorkoutOpen
        self.now = now
        self.zone = zone
        status = backups.status
        canUndo = backups.canUndoRestore
    }

    private var words: BackupWords { BackupWords(now: now(), zone: zone()) }

    public var card: Card {
        let words = words
        if let restore = status.lastRestore, canUndo {
            return Card(
                heading: "Restored",
                title: "The copy from \(words.dayInASentence(restore.copyMadeAt))",
                line: "At \(words.time(restore.restoredAt)). What was here before is kept.",
                isFailure: false,
                copyButton: "Make a copy now",
                offersUndo: true
            )
        }
        let title = status.lastCopy.map(words.moment) ?? "No copy yet"
        guard status.hasFailed, let failure = status.lastFailure else {
            return Card(
                heading: "Last copy",
                title: title,
                line: placeLine,
                isFailure: false,
                copyButton: "Make a copy now",
                offersUndo: false
            )
        }
        return Card(
            heading: "Last copy",
            title: title,
            line: Self.failureLine(failure, words: words),
            isFailure: true,
            copyButton: "Try again",
            offersUndo: false
        )
    }

    /// "iCloud Drive · 14 copies", the count once read.
    private var placeLine: String {
        guard case .loaded(let rows) = copies else { return "iCloud Drive" }
        return "iCloud Drive · \(BackupWords.count(rows.count, "copy", "copies"))"
    }

    /// "The copy at 8:15 PM failed: there is no room left in iCloud for the copy."
    static func failureLine(_ failure: BackupStatus.Failure, words: BackupWords) -> String {
        let time = words.time(failure.failedAt)
        let when =
            switch words.relative(failure.failedAt) {
            case .today: "at \(time)"
            case .yesterday: "yesterday at \(time)"
            case .other(let day): "on \(day) at \(time)"
            }
        return "The copy \(when) failed: \(failure.reason.prefix(1).lowercased() + failure.reason.dropFirst())"
    }

    /// The page shows, or storage rang: the status and the copies read again.
    public func read() async {
        status = backups.status
        canUndo = backups.canUndoRestore
        do {
            show(try await backups.copies())
        } catch {
            let failure = StorageFailure(reason: String(describing: error))
            logger.error("The copies could not be read: \(failure.reason, privacy: .public)")
            copies = .failed(failure)
        }
        status = backups.status
    }

    /// The copies' rows: what `read` found, or a designed state's before its picture.
    package func show(_ copies: [BackupCopy]) {
        let words = words
        self.copies = .loaded(
            copies.map { Row(copy: $0, moment: words.moment($0.madeAt), size: BackupWords.size($0.bytes)) })
    }

    public func open(_ row: Row) {
        let copy = BackupCopyModel(copy: row.copy, backups: backups, isWorkoutOpen: isWorkoutOpen, now: now, zone: zone)
        copy.restored = { [weak self, weak copy] in
            guard let self, let copy else { return }
            closeCopy(copy)
            Task { await self.read() }
        }
        openCopy(copy)
    }

    public func copyNow() async {
        await attempt(.copying, "Could not make a copy") { try await backups.copyNow() }
    }

    /// Undo restore: Apple's dialog first, unless a workout is open, which refuses it.
    public func askUndo() {
        guard !isWorkoutOpen() else {
            refuse("Could not undo the restore")
            return
        }
        asksUndo = true
    }

    /// The dialog's message: when the restore was.
    public var undoMessage: String {
        let time = status.lastRestore.map { words.time($0.restoredAt) } ?? ""
        return "What APEX held before the restore at \(time) is put back in place of what is here now."
    }

    public func undo() async {
        asksUndo = false
        await attempt(.undoing, "Could not undo the restore") { try await backups.undoRestore() }
    }

    /// A restore or undo while a workout is open would change rows under the live screen: refused, saying why.
    private func refuse(_ title: String) {
        failureTitle = title
        failure = StorageFailure(reason: BackupCopyModel.workoutOpen)
    }

    private func attempt(_ kind: Work, _ title: String, _ action: () async throws -> Void) async {
        guard work == nil else { return }
        work = kind
        do {
            try await action()
        } catch {
            failureTitle = title
            failure = StorageFailure(reason: String(describing: error))
            logger.error("\(title, privacy: .public): \(String(describing: error), privacy: .public)")
        }
        work = nil
        await read()
    }
}

extension BackupModel: nonisolated Hashable {
    public nonisolated static func == (lhs: BackupModel, rhs: BackupModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
