import Core

/// Where a run's weeks and sessions land: first as the day it started alone would have them, then as each choice
/// of the day its week opens on and each pause moves them, in the order they happened. The pause's rule is turn
/// 19's of overview-decisions, locked: "you pick up at the session you left off, on its own weekday, the next time
/// that weekday comes round; days before it are free; nothing is skipped because of a pause; later weeks move by
/// whole weeks; no restart". The choice's is turn 21's and the README's (Program actions): "only the day the week
/// starts", "Starts next week, <day>. This week stays as it is."
extension ProgramRun {
    /// A week of the run where its choices and its pauses leave it.
    struct PlacedWeek {
        /// The day the week opens. Nil while a pause leaves it undated.
        var firstDay: Day?
        var sessions: [ScheduledSession]
        /// How many days the choices made during the week before it have moved this week's opening. A choice made
        /// again in that week is counted from the day the week would have opened without them.
        var daysChosen = 0
    }

    private static let daysInAWeek = 7

    /// The sessions of a week of the run by their place in it: those on the day the week opens, then those a day
    /// later, through its seven days. The training days are the program's, so a session's place never changes;
    /// the day of the week it lands on does, when another day is chosen for the week to open on. Counted from the
    /// weekday the run started on: issue 113, where a run's weeks begin after a mid-week start, changes this line.
    func sessionsByPlace(of program: Program) -> [[Program.Session]] {
        startedOn.weekday.week.map(program.sessions(on:))
    }

    /// Every week of `program` in order, then one more with no sessions: the week that would follow the last,
    /// whose first day is the day after the run's last.
    func weeks(of program: Program) -> [PlacedWeek] {
        // As the day the run started has them: week 1 is that day and the six after it, each session in its place
        // inside those seven days, and every later week seven days on.
        let places = sessionsByPlace(of: program)
        var weeks = (0...program.weekCount).map { index in
            let firstDay = startedOn.adding(days: index * Self.daysInAWeek)
            let sessions = places.enumerated().flatMap { place, sessions in
                sessions.map { ScheduledSession(session: $0, day: firstDay.adding(days: place)) }
            }
            return PlacedWeek(firstDay: firstDay, sessions: index < program.weekCount ? sessions : [])
        }
        // Then what he did, in the order he did it, each on what the earlier ones left. A choice made while the
        // run was paused counts as made on the day of the pause, and comes before it: nothing progresses while
        // paused, so the week it leaves alone is the week he paused in, and a session he left off in a later week
        // comes back on its new weekday. One made on the day of the resume comes after it: the days cannot say
        // which came first, and that way the week the run is then in stays as the sheet said it would.
        var choices = weekStarts[...]
        for pause in pauses.sorted(by: { $0.pausedOn < $1.pausedOn }) {
            guard let resumedOn = pause.resumedOn else { continue }
            while let choice = choices.first, choice.chosenOn < resumedOn {
                Self.open(&weeks, on: choice.weekday, chosenOn: min(choice.chosenOn, pause.pausedOn))
                choices.removeFirst()
            }
            let weeksLate = weeksLate(resuming: weeks, pausedOn: pause.pausedOn, resumedOn: resumedOn)
            move(&weeks, from: pause.pausedOn) { $0.adding(days: weeksLate * Self.daysInAWeek) }
        }
        for choice in choices {
            let pausedOn = openPause?.pausedOn ?? choice.chosenOn
            Self.open(&weeks, on: choice.weekday, chosenOn: min(choice.chosenOn, pausedOn))
        }
        // The pause he is in, last: what it holds has no day until he resumes. With no session left to come back
        // to it holds nothing, as a pause he came back from then moves nothing.
        if let openPause, leftOff(in: weeks, pausedOn: openPause.pausedOn) != nil {
            move(&weeks, from: openPause.pausedOn) { _ in nil }
        }
        return weeks
    }

    /// Opens every week after the one in progress on `day` on `weekday`: the day chosen for the run's week to open
    /// on, on the day it was chosen. The week in progress stays as it is, and lasts until the next one opens.
    /// That one opens on the first such weekday on or after the day it would have, and every later week and every
    /// session in them moves by the same days, so each session keeps its place in its week. With no week of the
    /// run after the one in progress, nothing moves.
    private static func open(_ weeks: inout [PlacedWeek], on weekday: Weekday, chosenOn day: Day) {
        // The week in progress is the last that had opened by the day; before the run's first day, its first.
        let current = weeks.lastIndex { week in week.firstDay.map { $0 <= day } ?? false } ?? 0
        // The last entry is the week that would follow the run's last.
        guard current + 2 < weeks.count, let next = weeks[current + 1].firstDay else { return }
        // The day it would have: without the choices made earlier in the week in progress. So a choice made
        // again in the same week replaces the one before it.
        let planned = next.adding(days: -weeks[current + 1].daysChosen)
        // And never on or before the day of the choice: no week opens in the past.
        let earliest = max(planned, day.adding(days: 1))
        let moved = earliest.adding(days: earliest.weekday.days(until: weekday)).days(since: next)
        weeks[current + 1].daysChosen += moved
        for index in weeks.indices where index > current {
            weeks[index].firstDay = weeks[index].firstDay?.adding(days: moved)
            weeks[index].sessions = weeks[index].sessions.map { scheduled in
                ScheduledSession(session: scheduled.session, day: scheduled.day?.adding(days: moved))
            }
        }
    }

    /// How many whole weeks a pause moves what it holds. The session left off is the first one planned on or after
    /// the day of the pause that was not done by that day (issue 176); it comes back on its own weekday, the first time that weekday comes round on or after
    /// the day of the resume. Resumed on or before that session's day, nothing moves; and nothing moves when no
    /// session is left.
    private func weeksLate(resuming weeks: [PlacedWeek], pausedOn: Day, resumedOn: Day) -> Int {
        guard let leftOff = leftOff(in: weeks, pausedOn: pausedOn) else { return 0 }
        let daysLate = resumedOn.days(since: leftOff)
        return daysLate > 0 ? (daysLate + Self.daysInAWeek - 1) / Self.daysInAWeek : 0
    }

    /// The day of the session left off by a pause on `pausedOn`: the first one planned on or after that day and
    /// not done by it. Nil when none is.
    private func leftOff(in weeks: [PlacedWeek], pausedOn: Day) -> Day? {
        weeks.indices.flatMap { index in
            weeks[index].sessions.filter { !isDone($0.session, inWeek: index + 1, by: pausedOn) }.compactMap(\.day)
        }
        .filter { $0 >= pausedOn }.min()
    }

    /// Whether a finished workout did `session` of week `week` on or before `day`. Done on the day of a pause, it
    /// was done before it: nothing is trained while a run is paused. Done later, the pause had already moved it.
    private func isDone(_ session: Program.Session, inWeek week: Int, by day: Day) -> Bool {
        done.contains { $0.week == week && $0.sessionID == session.id && $0.day <= day }
    }

    /// Gives a new day to everything a pause on `pausedOn` holds: every session planned on or after that day and not
    /// done by it, and the opening of every week that had not opened by it. A week that had opened stays opened,
    /// and lasts until the next one opens. A session done stays on its day, whichever week it is in.
    private func move(_ weeks: inout [PlacedWeek], from pausedOn: Day, to moved: (Day) -> Day?) {
        for index in weeks.indices {
            if let firstDay = weeks[index].firstDay, firstDay > pausedOn {
                weeks[index].firstDay = moved(firstDay)
            }
            weeks[index].sessions = weeks[index].sessions.map { scheduled in
                guard let day = scheduled.day, day >= pausedOn,
                    !isDone(scheduled.session, inWeek: index + 1, by: pausedOn)
                else { return scheduled }
                return ScheduledSession(session: scheduled.session, day: moved(day))
            }
        }
    }
}
