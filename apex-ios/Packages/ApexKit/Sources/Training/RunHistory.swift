/// A run and its finished workouts, oldest first: what History lists of it.
public struct RunHistory: Equatable, Sendable {
    /// With the times it was paused and its week starts chosen: a workout's planned day is worked out from them.
    public let run: ProgramRun
    /// Finished only, by when each started, with everything logged in it.
    public let workouts: [WorkoutRecord]

    public init(run: ProgramRun, workouts: [WorkoutRecord]) {
        self.run = run
        self.workouts = workouts
    }
}
