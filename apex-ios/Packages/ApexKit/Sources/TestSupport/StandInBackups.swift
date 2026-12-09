import Foundation
import Training

/// A backup that reaches nothing: what the designed states plug in where the app has its copies in iCloud Drive.
/// Its status, copies and figures are set by whoever makes it, never Ben's; what it is asked to do changes nothing.
package final class StandInBackups: BackupLibrary {
    package let status: BackupStatus
    package let canUndoRestore: Bool
    private let listed: [BackupCopy]
    private let phone: BackupContents
    private let held: [String: BackupContents]

    /// `copies` newest first; `held` what each copy holds, by its name.
    package init(
        status: BackupStatus,
        canUndoRestore: Bool = false,
        copies: [BackupCopy] = [],
        phone: BackupContents = BackupContents(workouts: 0, runs: 0, programs: 0, latestWorkout: nil),
        held: [String: BackupContents] = [:]
    ) {
        self.status = status
        self.canUndoRestore = canUndoRestore
        listed = copies
        self.phone = phone
        self.held = held
    }

    package func copy(on event: BackupSchedule.Event) async {}
    package func copies() async throws -> [BackupCopy] { listed }
    package func copyNow() async throws {}
    package func restore(_ copy: BackupCopy) async throws {}
    package func undoRestore() async throws {}

    package func contents(of copy: BackupCopy) async throws -> BackupContents {
        held[copy.name] ?? BackupContents(workouts: 0, runs: 0, programs: 0, latestWorkout: nil)
    }

    package func contents() async throws -> BackupContents { phone }
}
