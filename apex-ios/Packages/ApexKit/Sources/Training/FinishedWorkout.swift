import Foundation

/// A finished workout as Session detail reads it: its id, the run it was done in (so its program and the run's
/// dates are known), everything it holds, and what each of its exercises had done before it, which its PRs are
/// judged against.
public struct FinishedWorkout: Equatable, Sendable {
    /// The workout's stored id.
    public let id: UUID
    public let run: ProgramRun
    /// With its sets, ratings, ticks, answers and skip reasons.
    public let record: WorkoutRecord
    /// The heaviest weight for each count of reps over the logged sets of the finished workouts that started
    /// before this one, of any run: the history this workout's PRs are judged against, as History judges them.
    public let histories: [Exercise.ID: LiftHistory]

    public init(id: UUID, run: ProgramRun, record: WorkoutRecord, histories: [Exercise.ID: LiftHistory]) {
        self.id = id
        self.run = run
        self.record = record
        self.histories = histories
    }
}
