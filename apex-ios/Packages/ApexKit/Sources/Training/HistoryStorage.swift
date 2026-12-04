import Core

/// What History needs from storage: every finished workout there is, beside its run. One read, the whole of it
/// (decision 3: the group counts and Show N sessions need every workout; two years of training reads in
/// milliseconds). The contract is the domain's: the app's database implements it.
public protocol HistoryStorage {
    /// Every run with a finished workout, by the day it started (then when it was made, then its id), each with
    /// its finished workouts, and apart, the finished workouts without a program. A run with none is not in it.
    func history() throws -> WorkoutHistory
    /// The days a finished workout counts for (`WorkoutRecord.day`), of any run or of none: a done day wherever days
    /// are drawn by the record, Calendar and both week strips, so they can never disagree (Ben, 2026-12-04: the
    /// strips blank where Calendar was done, after a program was switched). A light read: no sets.
    func finishedWorkoutDays() throws -> Set<Day>
}
