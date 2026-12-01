import Core
import Foundation

/// A workout as stored: which session of which week of the run, when and where it started, when it finished, and
/// what was logged in it.
public struct WorkoutRecord: Equatable, Sendable {
    /// The week of the program, from 1.
    public let week: Int
    /// `Program.Session.id`.
    public let sessionID: String
    public let startedAt: Date
    /// Where he was when it started.
    public let zone: TimeZone
    /// Nil while it is in progress.
    public let finishedAt: Date?
    /// Every set that holds numbers, logged or not, by exercise id, then by number.
    public let sets: [LoggedSet]
    /// The protocols ticked.
    public let ticked: Set<ProtocolTick>
    /// Each exercise rated, with its RPE.
    public let ratings: [Exercise.ID: Int]
    /// The timed set running, if one is.
    public let timer: WorkoutTimer?

    public init(
        week: Int,
        sessionID: String,
        startedAt: Date,
        zone: TimeZone,
        finishedAt: Date? = nil,
        sets: [LoggedSet] = [],
        ticked: Set<ProtocolTick> = [],
        ratings: [Exercise.ID: Int] = [:],
        timer: WorkoutTimer? = nil
    ) {
        self.week = week
        self.sessionID = sessionID
        self.startedAt = startedAt
        self.zone = zone
        self.finishedAt = finishedAt
        self.sets = sets
        self.ticked = ticked
        self.ratings = ratings
        self.timer = timer
    }

    /// The day it counts for: the date it started, where he was (Ben, 2026-12-01, 9A). Home's This week and the
    /// Calendar mark this day; the Workout tab marks the session's own.
    public var day: Day { Day(startedAt, in: zone) }
}

/// A protocol ticked in a workout: its list and its name.
public struct ProtocolTick: Hashable, Sendable {
    public let part: ProtocolPart
    public let name: String

    public init(_ part: ProtocolPart, _ name: String) {
        self.part = part
        self.name = name
    }
}
