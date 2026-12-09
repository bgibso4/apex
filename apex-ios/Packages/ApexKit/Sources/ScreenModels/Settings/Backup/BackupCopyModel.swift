import Foundation
import OSLog
import Observation
import Training

/// One copy's page, pushed from the Backup page (Ben's pick B, 2026-12-08, B3): a table of the phone against the
/// copy, what differs bright, and Restore this copy inside the card, then Apple's dialog. Refused while a workout is
/// open. Once it went through, Home goes back to the Backup page, whose card says so.
@Observable public final class BackupCopyModel {
    /// One line of the table: what the phone holds, what the copy holds.
    public struct Line: Identifiable, Equatable, Sendable {
        public let name: String
        public let phone: String
        public let copy: String
        public var differs: Bool { phone != copy }
        public var id: String { name }
    }

    /// Why a restore is refused while a workout is open: it would change the rows under the live screen.
    static let workoutOpen = "Finish or discard the workout first."

    public let copy: BackupCopy
    /// The page's title: "Sun, Dec 6, 7:31 PM".
    public let title: String
    /// The table; nil until both are read.
    public private(set) var lines: Loaded<[Line]>?
    public private(set) var isRestoring = false
    /// Restore's dialog, until it is answered.
    public var asksRestore = false
    /// A restore that failed or was refused, for the alert.
    public var failure: StorageFailure?

    /// The restore went through: Home goes back to the Backup page.
    var restored: () -> Void = {}

    private let backups: any BackupLibrary
    private let isWorkoutOpen: () -> Bool
    private let words: BackupWords
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(
        copy: BackupCopy,
        backups: any BackupLibrary,
        isWorkoutOpen: @escaping () -> Bool,
        now: () -> Date,
        zone: () -> TimeZone
    ) {
        self.copy = copy
        self.backups = backups
        self.isWorkoutOpen = isWorkoutOpen
        words = BackupWords(now: now(), zone: zone())
        title = words.moment(copy.madeAt)
    }

    /// Reads both sides: the copy is fetched (downloaded first if it is only in iCloud) and checked.
    public func read() async {
        do {
            show(phone: try await backups.contents(), copy: try await backups.contents(of: copy))
        } catch {
            let failure = StorageFailure(reason: String(describing: error))
            logger.error("A copy's contents could not be read: \(failure.reason, privacy: .public)")
            lines = .failed(failure)
        }
    }

    /// The table: what `read` found, or a designed state's before its picture.
    package func show(phone: BackupContents, copy: BackupContents) {
        lines = .loaded(Self.lines(phone: phone, copy: copy, words: words))
    }

    static func lines(phone: BackupContents, copy: BackupContents, words: BackupWords) -> [Line] {
        let latest = { (contents: BackupContents) in contents.latestWorkout.map(words.day) ?? "None" }
        return [
            Line(name: "Workouts", phone: "\(phone.workouts)", copy: "\(copy.workouts)"),
            Line(name: "Runs", phone: "\(phone.runs)", copy: "\(copy.runs)"),
            Line(name: "Programs", phone: "\(phone.programs)", copy: "\(copy.programs)"),
            Line(name: "Latest workout", phone: latest(phone), copy: latest(copy)),
        ]
    }

    /// Restore this copy waits until both sides are read: a copy that cannot be read could not be put back either.
    public var canRestore: Bool {
        if case .loaded = lines { true } else { false }
    }

    /// Restore this copy: Apple's dialog first, unless a workout is open, which refuses it.
    public func askRestore() {
        guard !isWorkoutOpen() else {
            failure = StorageFailure(reason: Self.workoutOpen)
            return
        }
        asksRestore = true
    }

    /// The dialog's title.
    public var restoreQuestion: String { "Restore the copy from \(words.dayInASentence(copy.madeAt))?" }

    public func restore() async {
        asksRestore = false
        guard !isRestoring else { return }
        isRestoring = true
        do {
            try await backups.restore(copy)
            isRestoring = false
            restored()
        } catch {
            isRestoring = false
            failure = StorageFailure(reason: String(describing: error))
            logger.error("The restore failed: \(String(describing: error), privacy: .public)")
        }
    }
}

extension BackupCopyModel: nonisolated Hashable {
    public nonisolated static func == (lhs: BackupCopyModel, rhs: BackupCopyModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
