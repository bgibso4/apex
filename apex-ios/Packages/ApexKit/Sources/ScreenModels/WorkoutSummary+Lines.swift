import Training

nonisolated extension WorkoutSummary {
    /// "17 of 18 sets": a History row and Calendar's done card. "3 exercises · 10 sets" without a program, which
    /// planned none to count them against, and whose every workout is titled "Workout", so the row says what it held
    /// (mock 5, `docs/decisions/2026-12-04-workout-without-a-program/`).
    var setsLine: String {
        guard !hasPlan else { return "\(setsLogged) of \(setsPlanned) sets" }
        // Without a program every exercise is an add, so the adds with a set logged are the exercises done.
        return [Self.counted(added.count, "exercise"), Self.counted(setsLogged, "set")].joined(separator: " · ")
    }

    /// "1 set", "10 sets".
    private static func counted(_ count: Int, _ noun: String) -> String {
        count == 1 ? "1 \(noun)" : "\(count) \(noun)s"
    }

    /// "1 PR", "2 PRs". Nil with none.
    var recordsLine: String? {
        records.isEmpty ? nil : records.count == 1 ? "1 PR" : "\(records.count) PRs"
    }
}
