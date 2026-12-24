import Core
import Foundation
import OSLog
import Training

/// Session detail (Session Detail Demo; session-decisions): one finished workout, read whole, from History's row,
/// the Workout tab's done card or Workout complete's View session. Its ••• deletes it, asked first in the
/// system's dialog, and Edit session changes it in place, held in a draft until ✓ saves it in one write. Read when
/// made, and again when next shown once storage has rung (as History is).
@Observable public final class SessionDetailModel: Identifiable {
    /// The workout's stored id.
    public let id: UUID
    /// The page, or the failure of its read; nil once the workout is gone (deleted here or elsewhere).
    public private(set) var page: Loaded<SessionDetailPage?> = .loaded(nil)
    /// Delete session was picked: the system's dialog asks.
    public var isAskingToDelete = false
    /// A delete or a save that failed: the alert says it, and the page stays.
    public var failure: StorageFailure?
    /// Edit session's changes, while it is open; nil on the read page.
    public var draft: SessionDraft?
    /// Close was tapped with changes made: the system's dialog asks to discard them.
    public var isAskingToDiscard = false
    /// The remove-exercise trash was tapped: the system's dialog asks about this card.
    public var removing: SessionExerciseCard?
    /// The exercise whose card the page opens at: set when a row of its Exercise detail opened the workout ("already
    /// scrolled to the exercise": APEX README, Exercise detail). Nil from every other way in, which opens at the top.
    public var focus: Exercise.ID?
    /// Storage changed since the last read: it is read again when next shown, never at each write.
    private var isStale = false
    /// The workout as last read: what Edit session starts from.
    private var record: WorkoutRecord?

    /// Takes the page off the path: once it is deleted, or found gone. Whoever pushed it sets it.
    public var leave: () -> Void = {}
    /// Pushes an exercise's Exercise detail on the path the page is on. Whoever pushed it sets it.
    var showExercise: (Exercise) -> Void = { _ in }

    private let storage: any SessionDetailStorage & UnitsStorage & RunLogStorage & HistoryStorage
    /// The app's catalogue as `ProgramsModel` has it at each read, so an exercise edited since this model was made
    /// is named as edited, in a program or not.
    private let catalog: () -> ExerciseCatalog
    private let recovery: (any RecoverySource)?
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// `recovery` is where That day reads from, through its gateway; nil for none, which leaves the card out.
    public init(
        id: UUID,
        storage: any SessionDetailStorage & UnitsStorage & RunLogStorage & HistoryStorage,
        recovery: (any RecoverySource)? = nil,
        catalog: @autoclosure @escaping () -> ExerciseCatalog = .unedited
    ) {
        self.id = id
        self.storage = storage
        self.recovery = recovery
        self.catalog = catalog
        read()
    }

    /// `workout`'s program and session: none and `Program.Session.withoutProgram` for a workout without a program.
    private static func session(
        of workout: FinishedWorkout, among programs: [Program]
    ) throws -> (Program?, Program.Session) {
        guard let run = workout.run else { return (nil, .withoutProgram) }
        guard let program = programs.first(where: { $0.id == run.programID }),
            let session = program.sessions.first(where: { $0.id == workout.record.place?.sessionID })
        else {
            throw HistoryEntry.NotInThisBuild(
                description: "The session is of a program this build does not have: \(run.programID)")
        }
        return (program, session)
    }

    /// Reads it again. A workout no longer there takes the page off the path.
    public func read() {
        isStale = false
        record = nil
        page = .reading("The session", logger: logger) {
            guard let workout = try storage.finishedWorkout(id) else { return nil }
            record = workout.record
            let catalog = catalog()
            let (program, session) = try Self.session(of: workout, among: catalog.programs)
            return SessionDetailPage(
                program: program,
                session: session,
                workout: workout,
                catalog: catalog,
                recovery: recovery(on: workout.record.day),
                runs: try runs(with: workout.record),
                measures: Measures(try storage.units()))
        }
        if case .loaded(nil) = page { leave() }
    }

    /// Storage changed (the bell): read again when next shown.
    public func storageChanged() { isStale = true }

    /// The page is shown: read again if storage changed since the last read.
    public func appear() {
        if isStale { read() }
    }

    /// ••• › Edit session: the page turns to its edit form, on the workout as last read.
    public func startEditing() {
        draft = record.flatMap(SessionDraft.init)
        // The page opens at the exercise once: Edit session, and the page it comes back to, open at their tops.
        focus = nil
    }

    /// The form's change to the draft: taken only while Edit session is open. A field writes once more as the form
    /// leaves; taken after ✓ or Discard, that late change opened Edit session again (`LiveWorkoutModel.changeNote`).
    public func changeDraft(_ changed: SessionDraft) {
        guard draft != nil else { return }
        draft = changed
    }

    /// Close: with changes made the dialog asks first; with none the page is read again as it was.
    public func close() {
        if draft?.isChanged == true { isAskingToDiscard = true } else { draft = nil }
    }

    /// Discard Changes, confirmed: the draft goes, nothing is written.
    public func discard() {
        isAskingToDiscard = false
        draft = nil
    }

    /// ✓: the draft saved in one write, then the page read again, its PRs, Sets and Avg RPE worked out from what is
    /// stored. A write that fails is said, and the form stays with its changes.
    public func save() {
        guard let draft, draft.isChanged else { return }
        failure = StorageFailure.writing("Could not save the session", logger: logger) {
            try storage.saveWorkout(id, draft.edit)
        }
        guard failure == nil else { return }
        self.draft = nil
        read()
    }

    /// An exercise's card on the read page: its Exercise detail (follow-up 2 of the 2026-12-02 export). While
    /// Edit session is open a card opens nothing.
    public func open(_ card: SessionExerciseCard) {
        guard draft == nil else { return }
        showExercise(card.exercise)
    }

    /// The remove-exercise trash beside Add set: the dialog asks first (session-decisions, turn 10a).
    public func askToRemove(_ card: SessionExerciseCard) { removing = card }

    /// Remove Exercise, confirmed: its sets and rating leave the draft.
    public func confirmRemove() {
        if let removing { draft?.removeExercise(removing.id) }
        removing = nil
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

    /// The runs of the workout's day that go with it (`CardioFold`): a day with no run reads nothing more.
    private func runs(with record: WorkoutRecord) throws -> [LoggedRun] {
        let runs = try storage.loggedRuns().filter { $0.day == record.day }
        guard !runs.isEmpty else { return [] }
        let workouts = try storage.history().workouts.filter { $0.day == record.day }
        return CardioFold(runs: runs, workouts: workouts).runs(with: record)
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
