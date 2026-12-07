import Core
import Foundation
import Store
import Training

/// The real store, until it is told to fail. The one storage that is not the real one: nothing can make the real
/// store fail from a test. Its one other job: standing in for the old app's file (`oldFile`), which only the store's
/// tests can build, by a write through the real store.
final class FailingStorage: AppStorage {
    struct Failed: Error {}

    var failsReads: Bool
    var failsWrites: Bool
    /// Fails the read of the run that ended last, alone: the read before it, of the run the app is on, works.
    var failsEndedRead = false
    /// Fails the read of the est. 1RMs, alone: the read of the run works.
    var failsMaxesRead = false
    /// Fails the read of what was done in each exercise the last time, alone.
    var failsLastTimesRead = false
    var failsHistoriesRead = false
    /// Fails History's read, alone.
    var failsHistoryRead = false
    /// Fails the read of the logged runs, alone.
    var failsRunsRead = false
    /// Fails the read of the Weight and Distance settings, alone.
    var failsUnitsRead = false
    /// Fails the read of the Notifications switches, alone.
    var failsNotificationSettingsRead = false
    /// Stands in for the old app's file, which only the store's tests can build: the import writes this through
    /// the real store, ringing its bell as the real import's write does, and reports what it returns.
    var oldFile: ((Store) throws -> CarryOverReport)?
    /// How many runs it has started.
    private(set) var starts = 0
    /// The real store it forwards to; internal for its extensions in other files.
    let store: Store

    init(_ store: Store, failsReads: Bool = false, failsWrites: Bool = false) {
        self.store = store
        self.failsReads = failsReads
        self.failsWrites = failsWrites
    }

    func currentRun() throws -> ProgramRun? {
        if failsReads { throw Failed() }
        return try store.currentRun()
    }

    func startRun(of programID: Program.ID, on day: Day) throws {
        if failsWrites { throw Failed() }
        try store.startRun(of: programID, on: day)
        starts += 1
    }

    func endRun(on day: Day) throws {
        if failsWrites { throw Failed() }
        try store.endRun(on: day)
    }

    func pauseRun(on day: Day) throws {
        if failsWrites { throw Failed() }
        try store.pauseRun(on: day)
    }

    func resumeRun(on day: Day) throws {
        if failsWrites { throw Failed() }
        try store.resumeRun(on: day)
    }

    func chooseWeekStart(_ weekday: Weekday, on day: Day) throws {
        if failsWrites { throw Failed() }
        try store.chooseWeekStart(weekday, on: day)
    }

    func lastEndedRun() throws -> EndedRun? {
        if failsReads || failsEndedRead { throw Failed() }
        return try store.lastEndedRun()
    }

    func endedRuns() throws -> [EndedRun] {
        if failsReads || failsEndedRead { throw Failed() }
        return try store.endedRuns()
    }

    func estimatedMaxes() throws -> [Exercise.ID: Double] {
        if failsReads || failsMaxesRead { throw Failed() }
        return try store.estimatedMaxes()
    }

    func openWorkout() throws -> WorkoutRecord? {
        if failsReads { throw Failed() }
        return try store.openWorkout()
    }

    func startWorkout(week: Int, sessionID: String, at moment: Date, in zone: TimeZone) throws {
        if failsWrites { throw Failed() }
        try store.startWorkout(week: week, sessionID: sessionID, at: moment, in: zone)
    }

    func startWorkoutWithoutProgram(at moment: Date, in zone: TimeZone) throws {
        if failsWrites { throw Failed() }
        try store.startWorkoutWithoutProgram(at: moment, in: zone)
    }

    func logSet(exerciseID: Exercise.ID, number: Int, values: SetValues, at moment: Date, in zone: TimeZone) throws {
        if failsWrites { throw Failed() }
        try store.logSet(exerciseID: exerciseID, number: number, values: values, at: moment, in: zone)
    }

    func startTimer(
        exerciseID: Exercise.ID, number: Int, values: SetValues, at moment: Date, in zone: TimeZone
    ) throws {
        if failsWrites { throw Failed() }
        try store.startTimer(exerciseID: exerciseID, number: number, values: values, at: moment, in: zone)
    }

    func saveSets(exerciseID: Exercise.ID, _ values: [Int: SetValues]) throws {
        if failsWrites { throw Failed() }
        try store.saveSets(exerciseID: exerciseID, values)
    }

    func rate(exerciseID: Exercise.ID, rpe: Int?) throws {
        if failsWrites { throw Failed() }
        try store.rate(exerciseID: exerciseID, rpe: rpe)
    }

    func note(exerciseID: Exercise.ID, _ text: String) throws {
        if failsWrites { throw Failed() }
        try store.note(exerciseID: exerciseID, text)
    }

    func reorder(_ slotIDs: [Exercise.ID], removing: [Exercise.ID]) throws {
        if failsWrites { throw Failed() }
        try store.reorder(slotIDs, removing: removing)
    }

    func swap(_ planned: Exercise.ID, for exerciseID: Exercise.ID, because reason: SwapReason?) throws {
        if failsWrites { throw Failed() }
        try store.swap(planned, for: exerciseID, because: reason)
    }

    func undoSwap(of planned: Exercise.ID) throws {
        if failsWrites { throw Failed() }
        try store.undoSwap(of: planned)
    }

    func replaceAdded(_ added: Exercise.ID, with exerciseID: Exercise.ID, plan: WorkoutChange.Plan) throws {
        if failsWrites { throw Failed() }
        try store.replaceAdded(added, with: exerciseID, plan: plan)
    }

    func addToWorkout(_ exerciseID: Exercise.ID, plan: WorkoutChange.Plan, order: [Exercise.ID]?) throws {
        if failsWrites { throw Failed() }
        try store.addToWorkout(exerciseID, plan: plan, order: order)
    }

    func editSets(_ edits: [SetsEdit]) throws {
        if failsWrites { throw Failed() }
        try store.editSets(edits)
    }

    func answer(exerciseID: Exercise.ID, _ answer: ProgressionAnswer?) throws {
        if failsWrites { throw Failed() }
        try store.answer(exerciseID: exerciseID, answer)
    }

    func skip(_ exerciseIDs: [Exercise.ID], because reason: SkipReason?) throws {
        if failsWrites { throw Failed() }
        try store.skip(exerciseIDs, because: reason)
    }

    func unlogSet(exerciseID: Exercise.ID, number: Int) throws {
        if failsWrites { throw Failed() }
        try store.unlogSet(exerciseID: exerciseID, number: number)
    }

    func skipRest() throws {
        if failsWrites { throw Failed() }
        try store.skipRest()
    }

    func tick(_ tick: ProtocolTick, at moment: Date, in zone: TimeZone) throws {
        if failsWrites { throw Failed() }
        try store.tick(tick, at: moment, in: zone)
    }

    func untick(_ tick: ProtocolTick) throws {
        if failsWrites { throw Failed() }
        try store.untick(tick)
    }

    func finishWorkout(at moment: Date) throws {
        if failsWrites { throw Failed() }
        try store.finishWorkout(at: moment)
    }

    func discardWorkout() throws {
        if failsWrites { throw Failed() }
        try store.discardWorkout()
    }

    func finishedWorkouts() throws -> [WorkoutRecord] {
        if failsReads { throw Failed() }
        return try store.finishedWorkouts()
    }

    func lastTimes(of exerciseIDs: [Exercise.ID]) throws -> [Exercise.ID: LastTime] {
        if failsReads || failsLastTimesRead { throw Failed() }
        return try store.lastTimes(of: exerciseIDs)
    }

    func liftHistories(of exerciseIDs: [Exercise.ID]) throws -> [Exercise.ID: LiftHistory] {
        if failsReads || failsHistoriesRead { throw Failed() }
        return try store.liftHistories(of: exerciseIDs)
    }

    func history() throws -> WorkoutHistory {
        if failsReads || failsHistoryRead { throw Failed() }
        return try store.history()
    }

    func finishedWorkoutDays() throws -> Set<Day> {
        if failsReads { throw Failed() }
        return try store.finishedWorkoutDays()
    }

    func finishedWorkout(_ id: UUID) throws -> FinishedWorkout? {
        if failsReads { throw Failed() }
        return try store.finishedWorkout(id)
    }

    func deleteWorkout(_ id: UUID) throws {
        if failsWrites { throw Failed() }
        try store.deleteWorkout(id)
    }

    func saveWorkout(_ id: UUID, _ edit: SessionEdit) throws {
        if failsWrites { throw Failed() }
        try store.saveWorkout(id, edit)
    }

    func units() throws -> Units {
        if failsReads || failsUnitsRead { throw Failed() }
        return try store.units()
    }

    func loggedRuns() throws -> [LoggedRun] {
        if failsReads || failsRunsRead { throw Failed() }
        return try store.loggedRuns()
    }

    func saveRun(_ run: LoggedRun) throws {
        if failsWrites { throw Failed() }
        try store.saveRun(run)
    }

    func deleteRun(_ id: UUID) throws {
        if failsWrites { throw Failed() }
        try store.deleteRun(id)
    }

    func setWeightUnit(_ unit: WeightUnit) throws {
        if failsWrites { throw Failed() }
        try store.setWeightUnit(unit)
    }

    func setDistanceUnit(_ unit: DistanceUnit) throws {
        if failsWrites { throw Failed() }
        try store.setDistanceUnit(unit)
    }

    func notificationSettings() throws -> NotificationSettings {
        if failsReads || failsNotificationSettingsRead { throw Failed() }
        return try store.notificationSettings()
    }

    func setRestTimer(_ isOn: Bool) throws {
        if failsWrites { throw Failed() }
        try store.setRestTimer(isOn)
    }

    func setPainCheckIn(_ isOn: Bool) throws {
        if failsWrites { throw Failed() }
        try store.setPainCheckIn(isOn)
    }
}
