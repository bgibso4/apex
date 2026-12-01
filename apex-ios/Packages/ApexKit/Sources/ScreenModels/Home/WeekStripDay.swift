import Core

/// One day of a week's strip, on Home's This week card and on the Workout tab: its letter, its date and how its
/// circle is drawn. Design: home-decisions,
/// the Locked table ("Week strip", "Day states") and turn 36b. Nothing records a session yet, so a day is never
/// done (moss) or missed (dashed): a day the run plans a session on is ringed, behind today or ahead.
public nonisolated struct WeekStripDay: Equatable, Sendable {
    public enum Mark: Sendable {
        /// Today, planned or not: the blue ring.
        case today
        /// A day the run dates a session on.
        case planned
        /// A rest day, and any day the run gives nothing: the bare date.
        case none
    }

    public let day: Day
    /// "T".
    public let letter: String
    /// The day of the month: "20".
    public let number: String
    public let mark: Mark

    /// The seven days of the calendar's week that holds today (`RunProgress.calendarWeek`). `planned` is the run's
    /// sessions by the day each is on.
    static func week(of progress: RunProgress, planned: [Day: [RunSession]]) -> [Self] {
        progress.calendarWeek.map { day in
            let mark: Mark = day == progress.today ? .today : planned[day] == nil ? .none : .planned
            return Self(day: day, letter: day.weekday.letter, number: day.dayOfMonth, mark: mark)
        }
    }
}
