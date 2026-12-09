import Foundation
import OSLog
import Observation
import Training

/// Welcome back (Ben's pick B, 2026-12-08, B5 kept): on a fresh install, while APEX holds no record and a copy is in
/// iCloud Drive, a page of its own before Home offers the newest copy: Restore, or Start fresh. Nothing on the phone
/// would be lost, so Restore asks no dialog. Start fresh closes it for this launch.
@Observable public final class WelcomeBackModel {
    public let copy: BackupCopy
    /// The copy's line: "Mon, Dec 7, 7:42 PM".
    public let moment: String
    /// "48 workouts · 11 runs · 2.1 MB"; the size alone until the copy is read, or if it cannot be.
    public private(set) var detail: String
    public private(set) var isRestoring = false
    /// A restore that failed, for the alert.
    public var failure: StorageFailure?

    /// Restored, or Start fresh: the app closes the page.
    var close: () -> Void = {}

    private let backups: any BackupLibrary
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(copy: BackupCopy, backups: any BackupLibrary, now: Date, zone: TimeZone) {
        self.copy = copy
        self.backups = backups
        moment = BackupWords(now: now, zone: zone).moment(copy.madeAt)
        detail = BackupWords.size(copy.bytes)
    }

    /// The copy's figures, for its line. A copy that cannot be read keeps the size alone: Restore says why.
    public func read() async {
        do {
            show(try await backups.contents(of: copy))
        } catch {
            logger.error("The newest copy could not be read: \(String(describing: error), privacy: .public)")
        }
    }

    /// The copy's figures in its line: what `read` found, or a designed state's before its picture.
    package func show(_ contents: BackupContents) {
        detail = [
            BackupWords.count(contents.workouts, "workout", "workouts"),
            BackupWords.count(contents.runs, "run", "runs"),
            BackupWords.size(copy.bytes),
        ].joined(separator: " · ")
    }

    public func restore() async {
        guard !isRestoring else { return }
        isRestoring = true
        do {
            try await backups.restore(copy)
            isRestoring = false
            close()
        } catch {
            isRestoring = false
            failure = StorageFailure(reason: String(describing: error))
            logger.error("The restore failed: \(String(describing: error), privacy: .public)")
        }
    }

    public func startFresh() {
        close()
    }
}
