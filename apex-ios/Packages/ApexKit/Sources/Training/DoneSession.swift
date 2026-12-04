import Core

/// A session of a run done by a finished workout: which session of which week, and the day it counts for (the
/// workout's `WorkoutRecord.day`). What a run's dates need of its workouts (`ProgramRun.done`): a pause moves what
/// was still to come, never a session already done.
public struct DoneSession: Equatable, Sendable {
    /// The week of the program, from 1.
    public let week: Int
    /// `Program.Session.id`.
    public let sessionID: String
    public let day: Day

    public init(week: Int, sessionID: String, on day: Day) {
        self.week = week
        self.sessionID = sessionID
        self.day = day
    }

    /// The session `workout` did, on the day it counts for. Nil for a workout without a program, which did none.
    public init?(_ workout: WorkoutRecord) {
        guard let place = workout.place else { return nil }
        self.init(week: place.week, sessionID: place.sessionID, on: workout.day)
    }
}
