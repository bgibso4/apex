import Foundation

/// What the live workout needs from storage (decision 4B: everything is written as it happens). Every write acts
/// on the workout in progress, of which there is one at most, and does nothing without one. The contract is the
/// domain's: the app's database implements it.
public protocol WorkoutStorage {
    /// The workout in progress, with all it holds. Nil when none is.
    func openWorkout() throws -> WorkoutRecord?

    /// Starts session `sessionID` of week `week` of the run the app is on, at `moment`, in `zone`. With no run, or
    /// with a workout in progress, nothing changes. A session of a week is done once: started again after it was
    /// finished, it throws.
    func startWorkout(week: Int, sessionID: String, at moment: Date, in zone: TimeZone) throws

    /// Keeps `values` in set `number` of `exerciseID`, logged or not, and leaves whether it is logged as it was.
    func saveSet(exerciseID: Exercise.ID, number: Int, values: SetValues) throws

    /// Logs set `number` of `exerciseID` with `values`, at `moment`, in `zone`. Its rest starts then.
    func logSet(exerciseID: Exercise.ID, number: Int, values: SetValues, at moment: Date, in zone: TimeZone) throws

    /// Takes set `number` of `exerciseID` back: not logged, its numbers kept. Its rest goes with it.
    func unlogSet(exerciseID: Exercise.ID, number: Int) throws

    /// Skips the rest that is running: the rest of the set logged last.
    func skipRest() throws

    /// Ticks a protocol at `moment`, or takes the tick back.
    func tick(_ tick: ProtocolTick, at moment: Date) throws
    func untick(_ tick: ProtocolTick) throws

    /// Finishes the workout in progress at `moment`, never before it started.
    func finishWorkout(at moment: Date) throws

    /// Removes the workout in progress and everything logged in it.
    func discardWorkout() throws

    /// The finished workouts of the run the app is on, without their sets: which session of which week each was,
    /// and the day it counts for.
    func finishedWorkouts() throws -> [WorkoutRecord]
}
