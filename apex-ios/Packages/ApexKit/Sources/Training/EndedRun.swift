import Core

/// A run that has ended: the run as it ran, its last day, and the workouts finished in it.
public struct EndedRun: Equatable, Sendable {
    /// The run's own id as stored: two runs of one program started on one day are still two.
    public let id: String
    /// The run, with the times it was paused and the days chosen for its week to open on.
    public let run: ProgramRun
    public let endedOn: Day
    /// The workouts finished in the run, oldest first, without their sets: which session of which week each was,
    /// and the day it counts for.
    public let workouts: [WorkoutRecord]

    public var programID: Program.ID { run.programID }

    public init(id: String, run: ProgramRun, endedOn: Day, workouts: [WorkoutRecord]) {
        self.id = id
        self.run = run
        self.endedOn = endedOn
        self.workouts = workouts
    }
}
