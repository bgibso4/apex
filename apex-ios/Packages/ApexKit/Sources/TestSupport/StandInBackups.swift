import Foundation
import Synchronization
import Training

/// A backup that reaches nothing: what the designed states plug in where the app has its copies in iCloud Drive.
/// Its status, copies and figures are set by whoever makes it, never Ben's; what it is asked to do changes nothing.
package final class StandInBackups: BackupLibrary {
    private struct State {
        var status: BackupStatus
        var canUndoRestore: Bool
        var copies: [BackupCopy]
        var phone: BackupContents
        var held: [String: BackupContents]
    }

    private let state: Mutex<State>

    /// `copies` newest first; `held` what each copy holds, by its name.
    package init(
        status: BackupStatus,
        canUndoRestore: Bool = false,
        copies: [BackupCopy] = [],
        phone: BackupContents = BackupContents(workouts: 0, runs: 0, programs: 0, latestWorkout: nil),
        held: [String: BackupContents] = [:]
    ) {
        state = Mutex(
            State(status: status, canUndoRestore: canUndoRestore, copies: copies, phone: phone, held: held))
    }

    package var status: BackupStatus { state.withLock { $0.status } }
    package var canUndoRestore: Bool { state.withLock { $0.canUndoRestore } }

    package func copy(on event: BackupSchedule.Event) async {}
    package func copies() async throws -> [BackupCopy] { state.withLock { $0.copies } }
    package func copyNow() async throws {}
    package func restore(_ copy: BackupCopy) async throws {}
    package func undoRestore() async throws {}

    package func contents(of copy: BackupCopy) async throws -> BackupContents {
        state.withLock { $0.held[copy.name] } ?? BackupContents(workouts: 0, runs: 0, programs: 0, latestWorkout: nil)
    }

    package func contents() async throws -> BackupContents { state.withLock { $0.phone } }
}
