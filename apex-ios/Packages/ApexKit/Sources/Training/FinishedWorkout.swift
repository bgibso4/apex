import Foundation

/// A finished workout as Session detail reads it: the run it was done in, if any (so its program and the run's
/// dates are known), everything it holds, and what each of its exercises had done before it, which its PRs are
/// judged against.
public struct FinishedWorkout: Equatable, Sendable {
    /// Nil for a workout without a program.
    public let run: ProgramRun?
    /// With its id, sets, ratings, ticks, answers, skip reasons and notes.
    public let record: WorkoutRecord
    /// The heaviest weight for each count of reps over the logged sets of the finished workouts that started
    /// before this one, of any run: the history this workout's PRs are judged against, as History judges them.
    public let histories: [Exercise.ID: LiftHistory]

    public init(run: ProgramRun?, record: WorkoutRecord, histories: [Exercise.ID: LiftHistory]) {
        self.run = run
        self.record = record
        self.histories = histories
    }
}
