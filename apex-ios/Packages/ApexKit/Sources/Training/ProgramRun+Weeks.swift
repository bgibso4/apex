import Core

/// Where a run's weeks and sessions land: first as the day it started alone would have them, then as each pause
/// moves them. The rule is turn 19's of overview-decisions, locked: "you pick up at the session you left off, on
/// its own weekday, the next time that weekday comes round; days before it are free; nothing is skipped because of
/// a pause; later weeks move by whole weeks; no restart".
extension ProgramRun {
    /// A week of the run where its pauses leave it.
    struct PlacedWeek {
        /// The day the week opens. Nil while a pause leaves it undated.
        var firstDay: Day?
        var sessions: [ScheduledSession]
    }

    private static let daysInAWeek = 7

    /// Every week of `program` in order, then one more with no sessions: the week that would follow the last,
    /// whose first day is the day after the run's last.
    func weeks(of program: Program) -> [PlacedWeek] {
        // As the day the run started has them: week 1 is that day and the six after it, each session on its
        // weekday inside those seven days, and every later week seven days on.
        var weeks = (0...program.weekCount).map { index in
            let firstDay = startedOn.adding(days: index * Self.daysInAWeek)
            let days = index < program.weekCount ? (0..<Self.daysInAWeek).map(firstDay.adding(days:)) : []
            return PlacedWeek(
                firstDay: firstDay,
                sessions: days.flatMap { day in
                    program.sessions(on: day.weekday).map { ScheduledSession(session: $0, day: day) }
                }
            )
        }
        // Each pause he came back from, in the order they began, on what the pauses before it left.
        for pause in pauses.sorted(by: { $0.pausedOn < $1.pausedOn }) {
            guard let resumedOn = pause.resumedOn else { continue }
            let weeksLate = Self.weeksLate(resuming: weeks, pausedOn: pause.pausedOn, resumedOn: resumedOn)
            Self.move(&weeks, from: pause.pausedOn) { $0.adding(days: weeksLate * Self.daysInAWeek) }
        }
        // The pause he is in, last: what it holds has no day until he resumes. With no session left to come back
        // to it holds nothing, as a pause he came back from then moves nothing.
        if let openPause, Self.leftOff(in: weeks, pausedOn: openPause.pausedOn) != nil {
            Self.move(&weeks, from: openPause.pausedOn) { _ in nil }
        }
        return weeks
    }

    /// How many whole weeks a pause moves what it holds. The session left off is the first one planned on or after
    /// the day of the pause; it comes back on its own weekday, the first time that weekday comes round on or after
    /// the day of the resume. Resumed on or before that session's day, nothing moves; and nothing moves when no
    /// session is left.
    private static func weeksLate(resuming weeks: [PlacedWeek], pausedOn: Day, resumedOn: Day) -> Int {
        guard let leftOff = leftOff(in: weeks, pausedOn: pausedOn) else { return 0 }
        let daysLate = resumedOn.days(since: leftOff)
        return daysLate > 0 ? (daysLate + daysInAWeek - 1) / daysInAWeek : 0
    }

    /// The day of the session left off by a pause on `pausedOn`: the first one planned on or after that day. Nil
    /// when none is.
    private static func leftOff(in weeks: [PlacedWeek], pausedOn: Day) -> Day? {
        weeks.flatMap(\.sessions).compactMap(\.day).filter { $0 >= pausedOn }.min()
    }

    /// Gives a new day to everything a pause on `pausedOn` holds: every session planned on or after that day, and
    /// the opening of every week that had not opened by it. A week that had opened stays opened, and lasts until
    /// the next one opens.
    private static func move(_ weeks: inout [PlacedWeek], from pausedOn: Day, to moved: (Day) -> Day?) {
        for index in weeks.indices {
            if let firstDay = weeks[index].firstDay, firstDay > pausedOn {
                weeks[index].firstDay = moved(firstDay)
            }
            weeks[index].sessions = weeks[index].sessions.map { scheduled in
                guard let day = scheduled.day, day >= pausedOn else { return scheduled }
                return ScheduledSession(session: scheduled.session, day: moved(day))
            }
        }
    }
}
