import Core
import Training

/// What Progress reads, once: History's one read and the run as Home has it (plan 2026-12-02-progress). Every page
/// of every chip is worked out from it, so a chip or an arrow reads nothing.
nonisolated struct ProgressHistory: Equatable, Sendable {
    /// Every finished workout, the newest first (`HistoryEntry.entries`).
    let entries: [HistoryEntry]
    /// Every run the app knows, the newest first: History's, and the run the app is on while it has no workout.
    let runs: [ProgressRun]
    let today: Day
    /// The weekday a calendar week opens on: the run's, as Calendar's weeks.
    let weekOpens: Weekday
    /// The program whose main lifts the page shows (Locked "Landing lifts"): the run the app is on's, else the
    /// run that ended last's.
    let program: Program?
    /// How many built-in exercises there are, the library's and the programs': All exercises' line.
    let exerciseCount: Int
    /// Every weight on the page is shown through it: the Weight setting, read with History.
    let measures: Measures

    init(
        entries: [HistoryEntry],
        history: [RunHistory],
        programs: [Program],
        today: Day,
        active: RunProgress?,
        lastEnded: RunProgress?,
        weekOpens: Weekday,
        measures: Measures
    ) {
        self.entries = entries
        self.measures = measures
        self.today = today
        self.weekOpens = weekOpens
        program = active?.program ?? lastEnded?.program
        exerciseCount = ExerciseCatalog(programs: programs, stored: StoredExercises()).exercises.count
        let known = history.reversed().compactMap { run -> ProgressRun? in
            // `entries` has already refused a run of a program this build does not have.
            guard let program = programs.first(where: { $0.id == run.run.programID }) else { return nil }
            return ProgressRun(
                RunProgress(run: run.run, of: program, on: today, workouts: run.workouts),
                endedOn: run.endedOn,
                id: run.id
            )
        }
        // The run the app is on is in History's read once it has a finished workout.
        let unlisted = history.contains { $0.endedOn == nil } ? nil : active.map { ProgressRun($0) }
        runs = (unlisted.map { [$0] } ?? []) + known
    }

    /// The first day the app knows of: the earliest of the first finished workout's and a run's first.
    var firstDay: Day? { (entries.map(\.day) + runs.map(\.progress.run.startedOn)).min() }

    /// The workouts that count for a day of `days`, the newest first.
    func entries(in days: ClosedRange<Day>) -> [HistoryEntry] {
        entries.filter { days.contains($0.day) }
    }

    /// The workouts of `run`, told by what they are and never by their day: a run ends on the day the next starts,
    /// so that day is in both runs' days.
    func entries(of run: ProgressRun) -> [HistoryEntry] {
        entries.filter { $0.ofRun?.id == run.id }
    }
}

nonisolated extension HistoryEntry {
    /// It was of a deload week of its program. Never without a program.
    var isDeload: Bool {
        guard let program = ofRun?.program, let week = record.place?.week else { return false }
        let weeks = program.blocks.flatMap(\.weeks)
        return weeks.indices.contains(week - 1) && weeks[week - 1].isDeload
    }
}
