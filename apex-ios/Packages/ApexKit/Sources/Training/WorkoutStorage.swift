import Foundation

/// What the live workout needs from storage (decision 4B: everything is written as it happens). Every write acts
/// on the workout in progress, of which there is one at most, and does nothing without one. The contract is the
/// domain's: the app's database implements it.
public protocol WorkoutStorage {
    /// The workout in progress, with all it holds. Nil when none is.
    func openWorkout() throws -> WorkoutRecord?

    /// Starts session `sessionID` of week `week` of the run the app is on, at `moment`, in `zone`. With no run, or
    /// with a workout in progress, nothing changes and it throws. A session of a week is done once: started again
    /// after it was finished, it throws.
    func startWorkout(week: Int, sessionID: String, at moment: Date, in zone: TimeZone) throws

    /// Starts a workout without a program at `moment`, in `zone`, whether a run is on or not (plan
    /// 2026-12-04-workout-without-a-program). With a workout in progress, nothing changes and it throws.
    func startWorkoutWithoutProgram(at moment: Date, in zone: TimeZone) throws

    /// Logs set `number` of `exerciseID` with `values`, at `moment`, in `zone`. Its rest starts then, and its
    /// timer, when it runs, stops.
    func logSet(exerciseID: Exercise.ID, number: Int, values: SetValues, at moment: Date, in zone: TimeZone) throws

    /// Starts the clock of set `number` of `exerciseID` at `moment`, in `zone` (▶), keeping its numbers, `values`
    /// (its set time among them), not logged. One set runs at a time: with one running, or no workout in progress,
    /// nothing starts and it throws. Logging that set stops it; Finish and ending the run log it with the seconds
    /// done (issue 152, item 17).
    func startTimer(
        exerciseID: Exercise.ID, number: Int, values: SetValues, at moment: Date, in zone: TimeZone) throws

    /// Keeps the numbers of each set of `exerciseID` given, by its number, and leaves whether it is logged as it
    /// was: the set editor's This set (one) or Remaining sets (it and the later ones not logged), in one write.
    func saveSets(exerciseID: Exercise.ID, _ values: [Int: SetValues]) throws

    /// Rates `exerciseID` (the RPE row: 6 to 10), or takes the rating back with nil. Rated again, it changes.
    func rate(exerciseID: Exercise.ID, rpe: Int?) throws

    /// Keeps `text` as `exerciseID`'s note (the card's Note sheet), or takes the note away when it is blank. Kept
    /// again, it changes. The workout's own note and the other exercises' stay.
    func note(exerciseID: Exercise.ID, _ text: String) throws

    /// Keeps `slotIDs` as the order of the workout's slots (Reorder's ✓), each slot known by its first exercise
    /// (`LiveWorkout.Slot.id`), and takes `removing`, exercises Ben added that the bin took, out of the workout, in
    /// one write. Kept again, it changes.
    func reorder(_ slotIDs: [Exercise.ID], removing: [Exercise.ID]) throws

    /// Swap: `exerciseID` stands in for the planned `planned`, taking its place in the chosen order in the same
    /// write, with why when Ben picked a reason. An exercise already in the workout is refused.
    func swap(_ planned: Exercise.ID, for exerciseID: Exercise.ID, because reason: SwapReason?) throws

    /// Undo swap: the planned `planned` is done again, back in its place.
    func undoSwap(of planned: Exercise.ID) throws

    /// Swap on an exercise Ben added (`added`): `exerciseID` takes its place in the order, planned by `plan`, and the
    /// first leaves the workout with what it had written. Refused once a set of `added` is logged, and for an
    /// exercise already in the workout.
    func replaceAdded(_ added: Exercise.ID, with exerciseID: Exercise.ID, plan: WorkoutChange.Plan) throws

    /// Add exercise: `exerciseID` joins the workout as `plan` sets it out (kept with it, so every screen plans it the
    /// same), and `order`, when given, is kept as the slots' order in the same write. An exercise already in the
    /// workout is refused.
    func addToWorkout(_ exerciseID: Exercise.ID, plan: WorkoutChange.Plan, order: [Exercise.ID]?) throws

    /// Edit sets' ✓: every exercise's change in one transaction, or none of them (plan 2026-12-03-edit-sets). With no
    /// workout in progress it throws.
    func editSets(_ edits: [SetsEdit]) throws

    /// Keeps Ben's answer to `exerciseID`'s progression prompt (✓ or ✕), or takes it back with nil (Undo). Answered
    /// again, it changes. A change to the exercise's sets or its rating takes the answer away in the same write.
    func answer(exerciseID: Exercise.ID, _ answer: ProgressionAnswer?) throws

    /// Keeps why each of `exerciseIDs` is skipped (the skip sheet), or takes it back with nil, in one write. Given
    /// again, it changes. Logging a set of an exercise takes its reason away in the same write.
    func skip(_ exerciseIDs: [Exercise.ID], because reason: SkipReason?) throws

    /// Takes set `number` of `exerciseID` back: not logged, its numbers kept. Its rest goes with it.
    func unlogSet(exerciseID: Exercise.ID, number: Int) throws

    /// Skips the rest that is running: the rest of the set logged last.
    func skipRest() throws

    /// Ticks a protocol at `moment`, in `zone`, or takes the tick back.
    func tick(_ tick: ProtocolTick, at moment: Date, in zone: TimeZone) throws
    func untick(_ tick: ProtocolTick) throws

    /// Finishes the workout in progress at `moment`, never before it started. A set running is logged with the
    /// seconds done by then (Ben: "a half-done set should be saved").
    func finishWorkout(at moment: Date) throws

    /// Removes the workout in progress and everything logged in it.
    func discardWorkout() throws

    /// The finished workouts of the run the app is on, without their sets: which session of which week each was,
    /// and the day it counts for.
    func finishedWorkouts() throws -> [WorkoutRecord]

    /// What was done in each of `exerciseIDs` the last time it was logged in a finished workout, of any run: its
    /// sets, its rating, where it was done and the weight taken at its progression prompt. An exercise never
    /// logged is not in it.
    func lastTimes(of exerciseIDs: [Exercise.ID]) throws -> [Exercise.ID: LastTime]

    /// The history each of `exerciseIDs`' PRs are judged against: the heaviest weight for each count of reps over
    /// the logged sets of finished workouts, of any run. An exercise with no such set is not in it.
    func liftHistories(of exerciseIDs: [Exercise.ID]) throws -> [Exercise.ID: LiftHistory]
}
