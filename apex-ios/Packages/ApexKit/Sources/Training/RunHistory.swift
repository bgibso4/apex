import Core

/// A run and its finished workouts, oldest first: what History lists of it.
public struct RunHistory: Equatable, Sendable {
    /// The run's own id as stored: two runs of one program started on one day are still two.
    public let id: String
    /// With the times it was paused and its week starts chosen: a workout's planned day is worked out from them.
    public let run: ProgramRun
    /// Finished only, by when each started, with everything logged in it.
    public let workouts: [WorkoutRecord]
    /// The run's last day. Nil for the run the app is on.
    public let endedOn: Day?

    public init(id: String, run: ProgramRun, workouts: [WorkoutRecord], endedOn: Day? = nil) {
        self.id = id
        self.run = run
        self.workouts = workouts
        self.endedOn = endedOn
    }
}
