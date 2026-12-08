import Core
import Foundation
import Training

/// What else was logged on the day the Workout tab shows, as a card straight under its day card: every session of
/// the run done that day but the day's own, then every run that day, one row each (workout-decisions 5b and 10a,
/// Locked; owner 2026-11-24: "always sits straight under the day card"). Headed "Logged today", "Logged that day",
/// or "Also …" under a day whose own session is done (the Workout demo's `alsoTitle`).
public nonisolated struct LoggedDay: Equatable, Sendable {
    /// "Logged today", "Also logged that day".
    public let title: String
    public let rows: [LoggedRow]

    package init(title: String, rows: [LoggedRow]) {
        self.title = title
        self.rows = rows
    }

    /// Nil when nothing else was logged on `day`. The sessions the run plans on it are the day card's, never a row;
    /// `isDone` says the card shows one done. `runs` are every run, in the read's order (newest first).
    init?(
        on day: Day,
        of progress: RunProgress,
        planned: [Day: [RunSession]],
        isDone: Bool,
        runs: [LoggedRun],
        measures: Measures
    ) {
        let own = Set((planned[day] ?? []).map { SessionPlace(week: $0.week, sessionID: $0.session.id) })
        let sessions = progress.workouts
            .filter { $0.day == day && $0.place.map { !own.contains($0) } ?? false }
            .sorted { $0.startedAt < $1.startedAt }
            .compactMap { Self.row(of: $0, planned: planned) }
        let rows = sessions + runs.filter { $0.day == day }.reversed().map { LoggedRow($0, measures: measures) }
        guard !rows.isEmpty else { return nil }
        let title =
            switch (isDone, day == progress.today) {
            case (false, true): "Logged today"
            case (false, false): "Logged that day"
            case (true, true): "Also logged today"
            case (true, false): "Also logged that day"
            }
        self.init(title: title, rows: rows)
    }

    /// Another day's session done on this one: its name, and "Monday’s session · 7:02 AM · 1 h 23 m", the day the
    /// run planned it on (the first, should one be planned twice). Nil for a workout with no stored id, which nothing
    /// could open, and for one whose session the run does not plan (a run's workout always is).
    private static func row(of workout: WorkoutRecord, planned: [Day: [RunSession]]) -> LoggedRow? {
        guard let id = workout.id, let place = workout.place,
            let (plannedOn, session) = planned.keys.sorted().lazy.compactMap({ day in
                planned[day]?.first { $0.week == place.week && $0.session.id == place.sessionID }
                    .map { (day, $0.session) }
            }).first
        else { return nil }
        let line = ["\(plannedOn.weekday.name)’s session", WorkoutWeek.when(workout)].compactMap(\.self)
        return LoggedRow(
            opens: .session(id), name: SessionCard.title(of: [session]), line: line.joined(separator: " · "))
    }
}
