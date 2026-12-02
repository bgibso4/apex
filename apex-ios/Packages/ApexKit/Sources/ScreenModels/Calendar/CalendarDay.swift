import Core

/// A day of Calendar's month: its date and how its circle is drawn (calendar-decisions, the Locked table: "Day
/// states", "Previous-program days"). Its marks are Home's This week's, the record: a day is done when a workout was
/// done that date.
public nonisolated struct CalendarDay: Equatable, Sendable {
    public enum Mark: Sendable {
        /// A workout of the run the app is on was done that date: the moss circle.
        case done
        /// A workout of an earlier run was done that date: the moss ring (turn 1, owner confirmed).
        case doneEarlier
        /// Today, with nothing done yet: the blue ring.
        case today
        /// A day ahead that the run dates a session on: the hollow ring.
        case planned
        /// A day behind today that the run dated a session on, with no workout that date: the dashed ring
        /// (`RunProgress.isNotLogged(plannedOn:)`).
        case notLogged
        /// A rest day, or a day no run gives anything: the bare date.
        case none
    }

    public let day: Day
    /// "20".
    public let number: String
    public let mark: Mark
    /// Today keeps its blue ring once done, round the moss, as This week draws it.
    public let isToday: Bool
}
