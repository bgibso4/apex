import Core
import Foundation

/// What a database holds, in the few figures a restore is judged by (issue 224, Ben's pick B, 2026-12-08): the copy
/// page's table, the phone against the copy, and Welcome back's line.
public nonisolated struct BackupContents: Equatable, Sendable {
    /// Finished workouts; an open one is not counted.
    public let workouts: Int
    /// Runs logged on the Run tab.
    public let runs: Int
    /// Runs of a program, ended or not.
    public let programs: Int
    /// The day the latest finished workout began, where it began; nil with none.
    public let latestWorkout: Day?

    public init(workouts: Int, runs: Int, programs: Int, latestWorkout: Day?) {
        self.workouts = workouts
        self.runs = runs
        self.programs = programs
        self.latestWorkout = latestWorkout
    }
}
