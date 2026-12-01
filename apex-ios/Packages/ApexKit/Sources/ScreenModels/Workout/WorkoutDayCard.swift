/// The Workout tab's day card, under its week strip: the session of the day picked, with the button its state
/// asks for, or the quiet rest day. Design: workout-decisions turns 3 (3c) and 4 (4a), and the day card's button
/// by state (Locked 2026-11-21).
public nonisolated enum WorkoutDayCard: Equatable, Sendable {
    /// What the button of a session not done says.
    public enum Action: Equatable, Sendable {
        /// Today's own session: the blue button.
        case start
        /// Another session of this week, behind or ahead: the tonal one.
        case doToday

        public var title: String {
            switch self {
            case .start: "Start Workout"
            case .doToday: "Do this today"
            }
        }
    }

    case session(SessionCard, Action)
    /// A session done, on whatever day: "· Done", or the day it was done when that is another
    /// ("Done Tue, Aug 18"), and when and how long. View session is drawn, inert until Session detail
    /// (segment 9); Delete workout sits beside it until then.
    case done(SessionCard)
    case rest(RestDayCard)
}
