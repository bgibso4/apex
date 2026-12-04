import Training

nonisolated extension WorkoutSummary {
    /// "17 of 18 sets": a History row and Calendar's done card. "10 sets" without a program, which planned none
    /// to count them against (plan 2026-12-04-workout-without-a-program, mock 5).
    var setsLine: String {
        hasPlan ? "\(setsLogged) of \(setsPlanned) sets" : setsLogged == 1 ? "1 set" : "\(setsLogged) sets"
    }

    /// "1 PR", "2 PRs". Nil with none.
    var recordsLine: String? {
        records.isEmpty ? nil : records.count == 1 ? "1 PR" : "\(records.count) PRs"
    }
}
