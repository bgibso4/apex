import Core

/// One day of a week's strip, on Home's This week card and on the Workout tab: its letter, its date and how its
/// circle is drawn. Design: home-decisions,
/// the Locked table ("Week strip", "Day states") and turn 36b. Nothing records a session yet, so a day is never
/// done (moss): a day the run plans a session on is ringed when it is ahead, and dashed when it is behind today.
public nonisolated struct WeekStripDay: Equatable, Sendable {
    public enum Mark: Sendable {
        /// Done: the moss circle with its tick. On Home a workout was done that date; on the Workout tab the day's
        /// own session is done, whatever day (APEX README, Week circles: the two meanings, by purpose).
        case done
        /// Today, planned or not: the blue ring.
        case today
        /// A day ahead that the run dates a session on: the hollow ring.
        case planned
        /// A day behind today that the run dated a session on and that is not done: the dashed ring. The Workout
        /// tab's day card says "Not logged" from it.
        case notLogged
        /// A rest day, and any day the run gives nothing: the bare date.
        case none
    }

    public let day: Day
    /// "T".
    public let letter: String
    /// The day of the month: "20".
    public let number: String
    public let mark: Mark
    /// Whether it is today, done or not: Done's hold and the tick's pop are today's. Once done, today is drawn as any
    /// done day (Ben, 2026-12-04; docs/decisions/2026-12-04-day-circle/).
    public let isToday: Bool
    /// A run was logged that date, whatever the circle, in both meanings: the dot under it, as Calendar's
    /// (`CalendarDay.hasCardio`; Ben, 2026-12-04, the day circle's round 2).
    public let hasCardio: Bool

    /// What was done on which day, from storage, whatever the run: the days a finished workout counts for, and the
    /// days a run was logged on.
    struct Days: Equatable {
        var workouts: Set<Day> = []
        var runs: Set<Day> = []
    }

    /// Which of the two meanings a strip's circles have.
    enum Meaning {
        /// Home's This week, the record: a day is done when a workout was done that date.
        case date
        /// The Workout tab, where he chooses what to do: a day is its planned session, done whatever day it was.
        case session
    }

    /// The seven days of the calendar's week that holds today (`RunProgress.calendarWeek`). `planned` is the run's
    /// sessions by the day each is on; `days` the days a finished workout counts for, of any run or none, and the
    /// days a run was logged on.
    ///
    /// On Home a day is done when a finished workout counts for it, whichever run it was of or none, as in Calendar:
    /// This week is a snapshot of Calendar (APEX README, Week circles; Ben, 2026-12-04, Home blank where Calendar was
    /// done after a program was switched). The Workout tab keeps the session's meaning, a day done when its planned
    /// session is, on whatever day; a day holding a workout of another run, or of none, is done there too, so it is
    /// never drawn missed. A day holding only this run's moved workout still reads by its own session.
    static func week(of progress: RunProgress, planned: [Day: [RunSession]], meaning: Meaning, days: Days) -> [Self] {
        progress.calendarWeek.map { day in
            let isDone =
                switch meaning {
                case .date: days.workouts.contains(day)
                case .session:
                    progress.isDone(plannedOn: day, planned: planned)
                        || (days.workouts.contains(day) && !progress.hasWorkout(on: day))
                }
            let isBehind = day < progress.today
            let mark: Mark =
                if isDone {
                    .done
                } else if day == progress.today {
                    .today
                } else if planned[day] == nil {
                    .none
                } else {
                    isBehind ? .notLogged : .planned
                }
            return Self(
                day: day,
                letter: day.weekday.letter,
                number: day.dayOfMonth,
                mark: mark,
                isToday: day == progress.today,
                hasCardio: days.runs.contains(day)
            )
        }
    }
}
