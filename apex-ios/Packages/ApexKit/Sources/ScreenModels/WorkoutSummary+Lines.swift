import Training

nonisolated extension WorkoutSummary {
    /// "17 of 18 sets": a History row and Calendar's done card.
    var setsLine: String { "\(setsLogged) of \(setsPlanned) sets" }

    /// "1 PR", "2 PRs". Nil with none.
    var recordsLine: String? {
        records.isEmpty ? nil : records.count == 1 ? "1 PR" : "\(records.count) PRs"
    }
}
