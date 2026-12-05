import Core
import Foundation
import Training

/// The Workout tab with a program running: this week's strip, the card of the day picked on it, and that day's
/// session laid out. Every day is the run's (`RunProgress.planned`), never the program's own weekday: a pause or a
/// changed week moves them. Design: design/export/app/workout.dc.html; workout-notes, "The Workout tab at rest".
///
/// A session done, on whatever day, is ticked and its card says so; one not done whose day is behind today reads as
/// not logged, on the strip and on its card (`WeekStripDay.Mark.notLogged`), and any not done that is not today's offers
/// Do this today (workout-decisions, Locked 2026-11-21: "offered on every unfinished session of the current week").
public nonisolated struct WorkoutWeek: Equatable, Sendable {
    /// The seven days of the calendar's week, as Home's This week card has them. Other weeks belong to Calendar.
    public let strip: [WeekStripDay]
    /// The day shown: the one picked on the strip, or today.
    public let picked: Day
    public let card: WorkoutDayCard
    /// The picked day's session laid out. Nil on a rest day, which has nothing under its card.
    public let plan: SessionPlan?
    /// What else was logged on the picked day, straight under its card. Nil when nothing was.
    public let logged: LoggedDay?
    /// The workout the done card shows: what its View session opens. Nil on any other card.
    let doneWorkout: UUID?

    /// `planned` is the run's sessions by the day each is on. `picked` is the day picked on the strip; a day that
    /// is not one of this week's seven is not shown, and the tab is on today. `maxes` are the est. 1RMs in pounds
    /// by exercise, their weights shown in `measures`. `days` are what was done on which day, whatever the run;
    /// `runs` every run logged, in the read's order (`RunLogStorage.loggedRuns()`, newest first).
    init(
        _ progress: RunProgress,
        planned: [Day: [RunSession]],
        picked: Day?,
        maxes: [Exercise.ID: Double],
        measures: Measures,
        days: WeekStripDay.Days,
        runs: [LoggedRun]
    ) {
        let today = progress.today
        let strip = WeekStripDay.week(of: progress, planned: planned, meaning: .session, days: days)
        let shown = picked.flatMap { day in strip.contains { $0.day == day } ? day : nil } ?? today
        self.strip = strip
        self.picked = shown
        // "Today · Thursday, Aug 20", and the day alone for another.
        let eyebrow = shown == today ? shown.todayLine : shown.weekdayNameMonthAndDay
        let loggedDay = {
            LoggedDay(on: shown, of: progress, planned: planned, isDone: $0, runs: runs, measures: measures)
        }
        guard let sessions = planned[shown], let week = sessions.first?.week else {
            // The footnote says what comes next from today only (the demo: `isToday`).
            let next = shown == today ? RestDayCard.Next(after: today, planned: planned) : nil
            card = .rest(RestDayCard(eyebrow: eyebrow, line: "Nothing planned", next: next))
            plan = nil
            doneWorkout = nil
            logged = loggedDay(false)
            return
        }
        let trained = sessions.map(\.session)
        plan = SessionPlan(of: trained, inWeek: week, of: progress.program, maxes: maxes, measures: measures)
        if let first = sessions.first, let done = progress.workout(doing: first.session, inWeek: first.week),
            progress.isDone(plannedOn: shown, planned: planned)
        {
            doneWorkout = done.id
            logged = loggedDay(true)
            let doneOn = done.day == shown ? "\(eyebrow) · Done" : "\(eyebrow) · Done \(done.day.weekdayMonthAndDay)"
            card = .done(
                SessionCard(
                    eyebrow: doneOn,
                    title: SessionCard.title(of: trained),
                    line: ([SessionPlan.count(of: trained)] + [Self.when(done)]).compactMap(\.self)
                        .joined(separator: " · ")
                ))
            return
        }
        doneWorkout = nil
        logged = loggedDay(false)
        card = .session(
            SessionCard(
                // The demo: "Monday, Aug 17 · Not logged" on a session whose day has passed; read off the strip, so a
                // day the strip ticks for another run's workout is never called not logged.
                eyebrow: strip.first { $0.day == shown }?.mark == .notLogged ? "\(eyebrow) · Not logged" : eyebrow,
                title: SessionCard.title(of: trained),
                line: SessionPlan.count(of: trained)
            ),
            shown == today ? .start : .doToday
        )
    }

    /// "7:02 AM · 1 h 23 m": when a workout started, where he was, and how long it took (workout-notes: "A
    /// duration of an hour or more is written 1 h 23 m").
    static func when(_ workout: WorkoutRecord) -> String? {
        guard let minutes = workout.minutes else { return nil }
        // Workout complete's spelling of a length: one everywhere.
        return "\(workout.timeOfDay) · \(SummaryStat.time(minutes: minutes).text)"
    }
}
