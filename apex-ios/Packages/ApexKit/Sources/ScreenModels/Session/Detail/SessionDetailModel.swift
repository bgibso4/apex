import Core
import Foundation
import OSLog
import Training

/// Session detail (Session Detail Demo; session-decisions): one finished workout, read whole, from History's row,
/// the Workout tab's done card or Workout complete's View session. Its ••• deletes it, asked first in the
/// system's dialog. Read when made and again when storage rings while it is shown.
@Observable public final class SessionDetailModel: Identifiable {
    /// The workout's stored id.
    public let id: UUID
    /// The page, or the failure of its read; nil once the workout is gone (deleted here or elsewhere).
    public private(set) var page: Loaded<SessionDetailPage?> = .loaded(nil)
    /// Delete session was picked: the system's dialog asks.
    public var isAskingToDelete = false
    /// A delete that failed: the alert says it, and the page stays.
    public var failure: StorageFailure?

    /// Takes the page off the path: once it is deleted, or found gone. Whoever pushed it sets it.
    public var leave: () -> Void = {}

    private let storage: any SessionDetailStorage
    private let programs: [Program]
    private let recovery: (any RecoverySource)?
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// `recovery` is where That day reads from, through its gateway; nil for none, which leaves the card out.
    public init(
        id: UUID,
        storage: any SessionDetailStorage,
        recovery: (any RecoverySource)? = nil,
        programs: [Program] = Program.builtIn
    ) {
        self.id = id
        self.storage = storage
        self.recovery = recovery
        self.programs = programs
        read()
    }

    /// Reads it again. A workout no longer there takes the page off the path.
    public func read() {
        page = .reading("The session", logger: logger) {
            guard let workout = try storage.finishedWorkout(id) else { return nil }
            guard let program = programs.first(where: { $0.id == workout.run.programID }),
                let session = program.sessions.first(where: { $0.id == workout.record.sessionID })
            else {
                throw HistoryEntry.NotInThisBuild(
                    description: "The session is of a program this build does not have: \(workout.run.programID)")
            }
            return SessionDetailPage(
                program: program, session: session, workout: workout, recovery: recovery(on: workout.record.day))
        }
        if case .loaded(nil) = page { leave() }
    }

    /// ••• › Delete session: the dialog asks.
    public func askToDelete() { isAskingToDelete = true }

    /// Delete Session, confirmed: the workout and all it holds go, and so does the page. A write that fails is
    /// said, and the page stays.
    public func confirmDelete() {
        isAskingToDelete = false
        failure = StorageFailure.writing("Could not delete the session", logger: logger) {
            try storage.deleteWorkout(id)
        }
        if failure == nil { leave() }
    }

    /// The day's recovery: nil with no source, nothing that day, or a read that failed (logged: context from
    /// outside the app takes nothing away, as on Home).
    private func recovery(on day: Day) -> RecoveryReport? {
        guard let recovery else { return nil }
        do {
            return try recovery.recovery(on: day, days: 1)
        } catch {
            logger.error("Recovery could not be read: \(String(describing: error), privacy: .public)")
            return nil
        }
    }
}

extension SessionDetailModel: nonisolated Hashable {
    public nonisolated static func == (lhs: SessionDetailModel, rhs: SessionDetailModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
