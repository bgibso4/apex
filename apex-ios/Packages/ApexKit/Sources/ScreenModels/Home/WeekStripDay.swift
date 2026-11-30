import Core

/// One day of Home's This week card: its letter, its date and how its circle is drawn. Design: home-decisions,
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

    /// "T".
    public let letter: String
    /// The day of the month: "20".
    public let number: String
    public let mark: Mark

    private static let daysInAWeek = 7

    /// The seven days of the calendar that hold today, from the day the run's week is listed from (the day last
    /// chosen, or the program's until one is: `ProgramRun.week(of:)`, as the overview's day tiles). The calendar's
    /// week and not the run's, which a changed week start or a pause can make longer than seven days: this card is
    /// a snapshot of Calendar (APEX README, Week circles). `planned` is the run's sessions by the day each is on.
    static func week(of progress: RunProgress, planned: [Day: [String]]) -> [Self] {
        let today = progress.today
        let opens = progress.run.week(of: progress.program).first?.weekday ?? today.weekday
        let first = today.adding(days: -opens.days(until: today.weekday))
        return (0..<daysInAWeek).map { offset in
            let day = first.adding(days: offset)
            let mark: Mark = day == today ? .today : planned[day] == nil ? .none : .planned
            return Self(letter: day.weekday.letter, number: day.dayOfMonth, mark: mark)
        }
    }
}
