import Core
import Foundation
import Training

/// A notification for when APEX is closed: what it says and when it comes. One of each kind at a time, so a new one
/// replaces the last (`Notifications.replace`). Never shown with the app open: the conformer's to hold.
public nonisolated struct Notice: Equatable, Sendable {
    /// Each kind is one identifier with the system.
    public enum Kind: String, Sendable, CaseIterable {
        /// When a rest ends (issue 153, 1c), while Settings' Rest timer is on.
        case restOver = "rest-over"
        /// When a live workout has been open two hours (issue 283).
        case longWorkout = "long-workout"
        /// The morning after a run, while its Pain after is not given and Settings' Pain check-in is on.
        case painCheckIn = "pain-check-in"
    }

    public let kind: Kind
    public let title: String
    public let body: String
    public let firesAt: Date

    init(_ kind: Kind, title: String, body: String, at firesAt: Date) {
        self.kind = kind
        self.title = title
        self.body = body
        self.firesAt = firesAt
    }

    /// The banner when a rest ends with the app not open (Ben, 2026-12-01, issue 153, 1c): "Rest over", and the next
    /// set under it ("Back Squat · set 3 · 245 lb × 8"), at the rest's end. None without a rest, or with no set left.
    public init?(restOver glance: WorkoutGlance) {
        guard let firesAt = glance.restEndsAt, let exercise = glance.exercise else { return nil }
        self.init(
            .restOver,
            title: "Rest over",
            body: "\(exercise.name) · set \(exercise.set) · \(exercise.words)",
            at: firesAt
        )
    }

    /// Issue 283 (Ben, 2026-12-03: "send a notification in the app if the activity is longer than 2 hours"): two
    /// hours after the workout started, so a forgotten one is ended rather than left running for days. A reminder
    /// that opens the app; buttons to end it or keep going are not decided (NEEDS BEN). The words are not designed.
    public init(longWorkout glance: WorkoutGlance) {
        self.init(
            .longWorkout,
            title: "Still training?",
            body: "\(glance.session) has been open for two hours.",
            at: glance.startedAt.addingTimeInterval(Self.longWorkout)
        )
    }

    /// How long a workout is open before it is asked about (issue 283).
    public static let longWorkout: TimeInterval = 2 * 60 * 60

    /// The check-in's reminder (plan 2026-12-03-run-check-in, part 2): at 8:00 in the phone's zone on the day after
    /// the run's day, the first day it is asked on (`PainCheckIn.daysAfter`). Its distance in the Distance setting's
    /// unit. The words are not designed (NEEDS BEN).
    init(painCheckIn run: LoggedRun, measures: Measures, zone: TimeZone) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let morning = run.day.adding(days: PainCheckIn.daysAfter.lowerBound).midnight(in: zone)
        // The calendar finds 8:00 whatever the day's clock change; the plain eight hours are only its fallback.
        let firesAt =
            calendar.date(bySettingHour: 8, minute: 0, second: 0, of: morning) ?? morning.addingTimeInterval(8 * 3600)
        self.init(
            .painCheckIn,
            title: "How’s the pain today?",
            body: "Rate \(run.day.weekday.short)’s \(measures.distanceWithUnit(run.meters)) run.",
            at: firesAt
        )
    }
}
