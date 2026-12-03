import Core
import Foundation

/// A workout as stored: which session of which week of the run, when and where it started, when it finished, and
/// what was logged in it.
public struct WorkoutRecord: Equatable, Sendable {
    /// Its stored id. Nil only for a record made in memory that was never read from storage.
    public let id: UUID?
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
    /// What Ben answered to each exercise's progression prompt.
    public let answers: [Exercise.ID: ProgressionAnswer]
    /// Why Ben skipped each exercise he gave a reason for on the skip sheet. Only an exercise with nothing logged
    /// has one: logging a set of it takes its reason away.
    public let skipReasons: [Exercise.ID: SkipReason]
    /// What Ben wrote about it: its own note and its exercises'.
    public let notes: WorkoutNotes
    /// The order Ben chose for its slots in Reorder, each slot known by its first exercise
    /// (`LiveWorkout.Slot.id`). Empty: the session's order.
    public let order: [Exercise.ID]
    /// The exercises swapped in and added (Swap, Add exercise), by when each was made.
    public let changes: [WorkoutChange]
    /// Each exercise's count of sets as Edit sets left it, in place of its plan's. An exercise not here has the
    /// plan's count (plan 2026-12-03-edit-sets).
    public let setCounts: [Exercise.ID: Int]

    public init(
        week: Int,
        sessionID: String,
        startedAt: Date,
        zone: TimeZone,
        finishedAt: Date? = nil,
        sets: [LoggedSet] = [],
        ticked: Set<ProtocolTick> = [],
        ratings: [Exercise.ID: Int] = [:],
        timer: WorkoutTimer? = nil,
        answers: [Exercise.ID: ProgressionAnswer] = [:],
        skipReasons: [Exercise.ID: SkipReason] = [:],
        notes: WorkoutNotes = WorkoutNotes(),
        order: [Exercise.ID] = [],
        changes: [WorkoutChange] = [],
        setCounts: [Exercise.ID: Int] = [:],
        id: UUID? = nil
    ) {
        self.id = id
        self.week = week
        self.sessionID = sessionID
        self.startedAt = startedAt
        self.zone = zone
        self.finishedAt = finishedAt
        self.sets = sets
        self.ticked = ticked
        self.ratings = ratings
        self.timer = timer
        self.answers = answers
        self.skipReasons = skipReasons
        self.notes = notes
        self.order = order
        self.changes = changes
        self.setCounts = setCounts
    }

    /// The day it counts for: the date it started, where he was (Ben, 2026-12-01, 9A). Home's This week and the
    /// Calendar mark this day; the Workout tab marks the session's own.
    public var day: Day { Day(startedAt, in: zone) }

    /// How long it took, in minutes: rounded, and at least 1 (the live demo's `Math.max(1, Math.round(clock / 60))`).
    /// Nil while it is in progress. Workout complete's Time and the done card's length.
    public var minutes: Int? {
        finishedAt.map { max(1, Int(($0.timeIntervalSince(startedAt) / 60).rounded())) }
    }

    /// The workout as Finish leaves it at `moment`: finished then, never before it started, and the set `running`,
    /// if one is, logged as it stopped (`LiveWorkout.Running.stopped(at:)`) with its timer gone: as the store writes
    /// it.
    public func finished(at moment: Date, running: LiveWorkout.Running? = nil) -> Self {
        let stopped = running.map { ($0, $0.stopped(at: moment)) }
        return Self(
            week: week,
            sessionID: sessionID,
            startedAt: startedAt,
            zone: zone,
            // Never before the set it logs (Finish as it is ends at the last set logged, which may come before ▶).
            finishedAt: max(moment, startedAt, stopped?.1.moment ?? moment),
            sets: sets.map { set in
                guard let (running, stop) = stopped, set.exerciseID == running.exerciseID, set.number == running.number,
                    !set.isLogged
                else { return set }
                var values = set.values
                values.seconds = stop.seconds
                return LoggedSet(exerciseID: set.exerciseID, number: set.number, values: values, loggedAt: stop.moment)
            },
            ticked: ticked,
            ratings: ratings,
            timer: running == nil ? timer : nil,
            // The set logged is its exercise's start, as with ■: its answer and skip reason go.
            answers: answers.filter { $0.key != running?.exerciseID },
            skipReasons: skipReasons.filter { $0.key != running?.exerciseID },
            notes: notes,
            order: order,
            changes: changes,
            id: id
        )
    }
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
