import Core

/// The stat row under Home's Program card: Adherence · PRs · Sessions (home-decisions 24a, Locked in turn 26:
/// "vertical fill columns + stat row (adherence · PRs · sessions)"; the Home demo's `showStats`), for the run the
/// app is on and for the one that ended.
nonisolated enum RunStats {
    /// Of the run `progress`, counted up to `last`: its adherence (`RunProgress.adherencePercent(endingOn:)`, "—"
    /// with none due yet), the PRs History judged in its workouts (`RunRecords.count(of:)`, as the celebration
    /// card and the Program summary count them; "—" while History is not read, a workout being open with a run on), and how
    /// many of its sessions are done (`RunProgress.sessionsDone`).
    static func of(_ progress: RunProgress, endingOn last: Day, history: [HistoryEntry]?) -> [Stat] {
        let adherence = progress.adherencePercent(endingOn: last).map { "\($0)%" }
        return [
            Stat(value: adherence ?? RunProgress.undated, label: "Adherence"),
            Stat(value: history.map { String(RunRecords.count(of: $0)) } ?? RunProgress.undated, label: "PRs"),
            Stat(value: String(progress.sessionsDone), label: "Sessions"),
        ]
    }
}
