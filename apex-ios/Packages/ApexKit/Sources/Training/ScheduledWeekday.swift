import Core

/// A day of a run's week with the sessions trained on it. None: a rest day.
public struct ScheduledWeekday: Equatable, Sendable {
    public let weekday: Weekday
    /// Two on one day keep the order the program writes them in.
    public let sessions: [Program.Session]
}
