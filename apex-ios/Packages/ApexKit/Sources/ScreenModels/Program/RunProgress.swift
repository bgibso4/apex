import Core
import Foundation
import Training

/// Where a run of a program stands on a day: what the screen of the active program knows beyond the program
/// itself. Everything here follows from the run (the day it started, the times it was paused and the days chosen
/// for its week to open on: `ProgramRun`) and the day it is.
package nonisolated struct RunProgress: Equatable, Sendable {
    let run: ProgramRun
    let program: Program
    let today: Day
    /// The run's finished workouts: what is done (`isDone`), and on which day (`hasWorkout`).
    let workouts: [WorkoutRecord]

    package init(run: ProgramRun, of program: Program, on today: Day, workouts: [WorkoutRecord] = []) {
        self.run = run
        self.program = program
        self.today = today
        self.workouts = workouts
    }

    /// How a day that is not known yet is written: while a run is paused nothing past the pause has one (APEX
    /// README, Program actions: "Ends shows “—”", and the mock's undated sessions).
    static let undated = "—"

    /// The week the run is in, from 1. Nil before its first day and past its last week. A paused run stays in the
    /// week it was paused in.
    package var week: Int? { run.week(on: today, of: program) }

    /// "Week 3 of 11": the week the run is in, of its program's. Nil outside the run's weeks.
    package var weekOfProgram: String? { week.map { "Week \($0) of \(program.weekCount)" } }

    /// Whether the run is past its last week. It is still the run the app is on until another starts or it is ended
    /// (Program complete is a later segment's). Never before its first day; and a run paused with a session left
    /// stays in the week it was paused in, whatever the day.
    package var isFinished: Bool { week == nil && today >= run.startedOn }

    /// How long a finished run ran and when: "11 weeks · Aug 3 – Oct 18". The days are the run's own, pauses and
    /// chosen week starts included, and so is the count: the whole weeks from its first day to its last, a part
    /// week counted, so the number always says the time between the two dates. Eleven for an eleven-week program
    /// that never stopped; twelve for one paused a week. Nil until the run is past its last week.
    package var ran: String? {
        guard isFinished, let last = run.lastDay(of: program) else { return nil }
        return "\(weeks(endingOn: last)) weeks · \(run.startedOn.monthAndDay) – \(last.monthAndDay)"
    }

    /// The whole weeks from the run's first day to `last`, a part week counted: what `ran` and the Program review
    /// say, so the number always says the time between the two dates.
    package func weeks(endingOn last: Day) -> Int {
        let days = last.days(since: run.startedOn) + 1
        return (days + Self.daysInAWeek - 1) / Self.daysInAWeek
    }

    /// Whether a week of the program follows the one the run is in. Not in its last week, nor outside its weeks.
    package var hasWeekAhead: Bool { week.map { $0 < program.weekCount } ?? false }

    /// The day the run was paused, while it is. Nil when it is not paused.
    package var pausedSince: Day? { run.openPause?.pausedOn }

    /// The block the run is in, by its place from 0. Nil outside the run's weeks.
    package var block: Int? { week.flatMap(program.blockIndex(ofWeek:)) }

    /// The run's sessions by the day each is on, each with its week of the program. One with no day (past an open
    /// pause) is on none. What a screen that shows days reads: Home's Today and This week, and the Workout tab.
    /// The planned days up to `last`: an ended run's, nothing after its last day (Home's This week, Calendar).
    func planned(through last: Day) -> [Day: [RunSession]] { planned.filter { $0.key <= last } }

    var planned: [Day: [RunSession]] {
        var planned: [Day: [RunSession]] = [:]
        for number in weekNumbers {
            for scheduled in run.sessions(inWeek: number, of: program) {
                guard let day = scheduled.day else { continue }
                planned[day, default: []].append(RunSession(session: scheduled.session, week: number))
            }
        }
        return planned
    }

    /// Whether a day the run plans a session on reads as not logged on Home's This week, which is the record: the
    /// day is behind today and no workout was done that date (APEX README, Week circles: on Home and Calendar "a
    /// day is ticked when a workout was done on that date"; Ben, 2026-11-30, the dashed ring).
    package func isNotLogged(plannedOn day: Day) -> Bool { day < today && !hasWorkout(on: day) }

    /// Whether a workout of the run was done on `day`, the day each counts for being its start's date where he was
    /// (Ben, 2026-12-01, 9A). Home's This week marks such a day done.
    package func hasWorkout(on day: Day) -> Bool { workouts.contains { $0.day == day } }

    /// The workout that did `session` of week `week`, whatever day it was done on: the Workout tab's meaning of a
    /// circle, "that day's session, ticked once that session is done" (workout-notes). Nil while it is not done.
    func workout(doing session: Program.Session, inWeek week: Int) -> WorkoutRecord? {
        workouts.first { $0.place == SessionPlace(week: week, sessionID: session.id) }
    }

    /// Whether a day of the Workout tab reads as missed: behind today, with a session planned that is not done on
    /// any day. The strip's dashed ring and the day card's "Not logged" both read it.
    func isMissed(plannedOn day: Day, planned: [Day: [RunSession]]) -> Bool {
        day < today && planned[day] != nil && !isDone(plannedOn: day, planned: planned)
    }

    /// The share of week `number`'s sessions done, from 0 to 1: of the sessions it plans, those a finished workout
    /// did, counted as the overview counts them ("3 of 5": `SessionLine.week`, `doneOfAll`). A week is full only
    /// with all of them done (Ben, 2026-12-02: "a full bar is you completed all the workouts"); 0 for a week that
    /// plans none.
    package func share(ofWeek number: Int) -> Double {
        SessionLine.week(number, of: self).doneShare
    }

    /// How many of the run's sessions are done: the overview's count over every week (Home's Sessions).
    package var sessionsDone: Int {
        weekNumbers.map { SessionLine.week($0, of: self).filter(\.isDone).count }.reduce(0, +)
    }

    /// The colour of week `number`'s share done on Home's Program card: the accent for the week the run is in,
    /// grey while it is paused there, moss for every other (the Home demo's `col`).
    package func ink(ofWeek number: Int) -> WeekBar.Ink {
        guard fill(ofWeek: number) == .current else { return .earned }
        return pausedSince == nil ? .underway : .paused
    }

    /// The share of the whole run's sessions due by `last` that are done, every week's tally added up (Program
    /// complete's Adherence, segment 7's plan, rule taken 7), as a whole percentage: rounded, but never to 100 with a session missed (199 of 200
    /// reads 99). Nil with no session due by `last`: there is nothing yet to keep up with.
    package func adherencePercent(endingOn last: Day) -> Int? {
        let tallies = weekNumbers.map { tally(ofWeek: $0, endingOn: last) }
        let due = tallies.map(\.due).reduce(0, +)
        guard due > 0 else { return nil }
        let adherence = Double(tallies.map(\.done).reduce(0, +)) / Double(due)
        return adherence < 1 ? min(Int((adherence * 100).rounded()), 99) : 100
    }

    /// The most weeks in a row with every session due done, of a run whose last day is `last` (Program complete's
    /// Best streak, segment 7's plan, rule taken 7). A week with none due breaks it.
    package func bestStreak(endingOn last: Day) -> Int {
        var best = 0
        var streak = 0
        for number in weekNumbers {
            let tally = tally(ofWeek: number, endingOn: last)
            streak = tally.due > 0 && tally.done == tally.due ? streak + 1 : 0
            best = max(best, streak)
        }
        return best
    }

    /// The longest run of the run's sessions done one after another, in the order they are trained, of a run whose
    /// last day is `last` (the Program review's Best streak in sessions, NEEDS BEN 2 of its plan). A session due by
    /// `last` and not done breaks it; one not due yet breaks nothing.
    package func bestSessionStreak(endingOn last: Day) -> Int {
        var best = 0
        var streak = 0
        for (week, scheduled) in scheduledSessions {
            if workout(doing: scheduled.session, inWeek: week) != nil {
                streak += 1
                best = max(best, streak)
            } else if let day = scheduled.day, day <= last {
                streak = 0
            }
        }
        return best
    }

    /// Whether workout `id` did the run's last session, so its Done opens the Program review (3c; NEEDS BEN 1 of
    /// its plan): it did a session no workout did before it; after it no session is left (none undone dated today
    /// or later, on the run's last day, nor undated); and its session is dated today or later (done on its day, or early), or is the run's
    /// last-dated one (done late). A missed session caught up after the end, or a session done again, is not it.
    package func didLastSession(_ id: UUID) -> Bool {
        guard let done = workouts.first(where: { $0.id == id }),
            let own = scheduledSessions.first(where: {
                done.place == SessionPlace(week: $0.week, sessionID: $0.scheduled.session.id)
            }),
            workout(doing: own.scheduled.session, inWeek: own.week)?.id == id
        else { return false }
        let lastDated = scheduledSessions.compactMap(\.scheduled.day).max()
        // Left: undone and dated today or later, undated, or on the run's last day (two sessions that day, done
        // late: only the second is the last).
        let left = scheduledSessions.contains { week, scheduled in
            (scheduled.day.map { $0 >= today || $0 == lastDated } ?? true)
                && workout(doing: scheduled.session, inWeek: week) == nil
        }
        guard !left, let day = own.scheduled.day else { return false }
        return day >= today || day == lastDated
    }

    /// Every session of the run with its week, week after week in the order they are trained.
    private var scheduledSessions: [(week: Int, scheduled: ScheduledSession)] {
        weekNumbers.flatMap { week in run.sessions(inWeek: week, of: program).map { (week, $0) } }
    }

    /// Week `number`'s sessions done, on whatever day, and those due: the done ones and those it dates on or before
    /// `last` still undone (a session done ahead of its day counts).
    private func tally(ofWeek number: Int, endingOn last: Day) -> (done: Int, due: Int) {
        let done = run.sessions(inWeek: number, of: program)
            .filter { workout(doing: $0.session, inWeek: number) != nil }.count
        return (done, done + missed(inWeek: number, endingOn: last).count)
    }

    /// The days of week `number`'s sessions dated on or before `last` and not done on any day.
    private func missed(inWeek number: Int, endingOn last: Day) -> [Day] {
        run.sessions(inWeek: number, of: program).compactMap { scheduled in
            guard let day = scheduled.day, day <= last, workout(doing: scheduled.session, inWeek: number) == nil
            else { return nil }
            return day
        }
    }

    /// The run's sessions done by a workout on a day of `days`, and those due there: the done ones, and those
    /// the run dates inside `days`, on or before `last`, that no workout did (Progress's Consistency over a page,
    /// plan 2026-12-02-progress, rule 12). A session counts where it was done, so one done ahead of its day counts,
    /// and one done on a later page is missed on neither.
    package func tally(in days: ClosedRange<Day>, endingOn last: Day) -> (done: Int, due: Int) {
        var tally = (done: 0, due: 0)
        for number in weekNumbers {
            for scheduled in run.sessions(inWeek: number, of: program) {
                if let workout = workout(doing: scheduled.session, inWeek: number) {
                    tally.done += days.contains(workout.day) ? 1 : 0
                    tally.due += days.contains(workout.day) ? 1 : 0
                } else if let day = scheduled.day, days.contains(day), day <= last {
                    tally.due += 1
                }
            }
        }
        return tally
    }

    /// The day of every session missed in a run whose last day is `last`: dated on or before it and not done on any
    /// day, in week order. What adherence counts as due and not done (the Program summary's Missed).
    package func missed(endingOn last: Day) -> [Day] {
        weekNumbers.flatMap { missed(inWeek: $0, endingOn: last) }
    }

    /// Every session the run plans, in all its weeks: the Program summary's "/ 55".
    package var sessionCount: Int {
        weekNumbers.map { run.sessions(inWeek: $0, of: program).count }.reduce(0, +)
    }

    /// The program's week numbers, from 1. A stride, since a closed range from 1 traps for a program with no weeks.
    private var weekNumbers: StrideThrough<Int> { stride(from: 1, through: program.weekCount, by: 1) }

    /// Whether every session the run plans on `day` is done, on whatever day: the Workout tab's tick.
    func isDone(plannedOn day: Day, planned: [Day: [RunSession]]) -> Bool {
        guard let sessions = planned[day], !sessions.isEmpty else { return false }
        return sessions.allSatisfy { workout(doing: $0.session, inWeek: $0.week) != nil }
    }

    /// The seven days of the calendar that hold today, from the day the run's week is listed from (the day last
    /// chosen, or the program's until one is: `ProgramRun.week(of:)`, as the overview's day tiles). The calendar's
    /// week and not the run's, which a changed week start or a pause can make longer than seven days: Home's This
    /// week is a snapshot of Calendar (APEX README, Week circles), and the Workout tab's strip shows the same days.
    var calendarWeek: [Day] {
        let first = today.adding(days: -weekOpens.days(until: today.weekday))
        return (0..<Self.daysInAWeek).map { first.adding(days: $0) }
    }

    /// The weekday the calendar's weeks open on: the day the run's week is listed from (`ProgramRun.week(of:)`).
    /// This week's strip and Calendar's grid both start on it.
    var weekOpens: Weekday { run.week(of: program).first?.weekday ?? today.weekday }

    private static let daysInAWeek = 7

    /// The line under a tab's title: the program, the week the run is in, then where that leaves it: paused,
    /// complete (home-decisions 13f), or the block it is in. A program of one block names none, and a run outside
    /// its weeks has no week to say. "Pillars · Week 3 of 11 · Hypertrophy".
    var subheader: String {
        let state: String? =
            if pausedSince != nil {
                "Paused"
            } else if isFinished {
                "Complete"
            } else {
                blockName
            }
        return [program.name, weekOfProgram, state].compactMap(\.self).joined(separator: " · ")
    }

    /// The name of the block the run is in. Nil outside the run's weeks, and for a program of one block.
    package var blockName: String? { week.flatMap(program.blockName(ofWeek:)) }

    /// How week `number` stands: behind the run, the one it is in, or ahead. Before the run's first day every week
    /// is ahead, and past its last week every week is behind.
    package func fill(ofWeek number: Int) -> WeekBar.Fill {
        guard let week else { return isFinished ? .done : .upcoming }
        if number == week { return .current }
        return number < week ? .done : .upcoming
    }

    /// The days the block at `index` runs: its first week's first day to its last week's last. Nil while a pause
    /// leaves either undated.
    package func days(ofBlock index: Int) -> ClosedRange<Day>? {
        let weeks = program.weeks(ofBlock: index)
        guard
            let first = run.firstDay(ofWeek: weeks.lowerBound, of: program),
            let last = run.lastDay(ofWeek: weeks.upperBound, of: program)
        else { return nil }
        return first...last
    }

    /// Where the block at `index` stands, in words: "Week 3 of 5" for the block the run is in, "Starts Sep 7" for
    /// one ahead, "Ended Sep 6" for one behind. The first two are the overview demo's
    /// (design/export/app/program.dc.html); it draws no block behind the run. Nil for a block whose days a pause
    /// leaves undated: there is no day to say.
    package func line(ofBlock index: Int) -> String? {
        let weeks = program.weeks(ofBlock: index)
        if let week, weeks.contains(week) {
            return "Week \(week - weeks.lowerBound + 1) of \(weeks.count)"
        }
        guard let days = days(ofBlock: index) else { return nil }
        return today < days.lowerBound
            ? "Starts \(days.lowerBound.monthAndDay)" : "Ended \(days.upperBound.monthAndDay)"
    }
}

nonisolated extension Program {
    /// The name of the block that holds week `number`, for a line that says where a week is. Nil for a program of
    /// one block, which names none (the Home demo's `single`), and for a number that is no week's.
    func blockName(ofWeek number: Int) -> String? {
        guard blocks.count > 1 else { return nil }
        return blockIndex(ofWeek: number).map { blocks[$0].name }
    }
}
