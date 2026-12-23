import Training

/// A main lift's tile: its est. 1RM over the page, how that compares, and its line (progress-decisions 11c;
/// plan 2026-12-02-progress, rules 6 to 9 and 21).
public nonisolated struct LiftTile: Equatable, Sendable, Identifiable {
    /// The lift: what its tile opens (Exercise detail).
    public let exercise: Exercise
    public var id: Exercise.ID { exercise.id }
    public var name: String { exercise.name }
    /// The mean of the best three sessions on the page, to the whole pound or kilogram: "413", "187". "–" with none.
    public let value: String
    /// "lb", "kg": the Weight setting's.
    public let unit: String
    /// That mean unrounded; nil with none (Set est. 1RM's line).
    let pounds: Double?
    /// Nil with nothing to compare.
    public let change: PercentChange?
    public let line: TrendLine

    /// The tile of `lift` on a page, and its change as a share, unrounded, for the hero's mean.
    static func tile(
        of lift: Exercise, on chip: ProgressChip, over period: ProgressPeriod, in history: ProgressHistory
    ) -> (tile: Self, change: Double?) {
        let every = LiftSessions(of: lift.id, in: history.entries)
        let own = { LiftSessions(of: lift.id, in: history.entries(of: $0)) }
        let change = every.change(on: chip, over: period, runs: history.runs, own: own)
        // A program's page is its run's sessions alone.
        let sessions = period.run.map(own) ?? every
        // All plots the best of each month, or longer (Locked "Training charts").
        let drawn = sessions.inside(
            period.days, bestOfEach: chip == .all ? ProgressBucket.of(chip, over: period.days) : nil)
        let pounds = sessions.estimatedMax(in: period.days)
        let tile = Self(
            exercise: lift,
            value: pounds.map { history.measures.wholeLoad($0, as: lift.weight) } ?? TrainingTile.none,
            unit: history.measures.weightUnit,
            pounds: pounds,
            change: change.map(PercentChange.init),
            line: TrendLine(drawn.map { ($0.day, $0.pounds) }, over: period.days)
        )
        return (tile, change)
    }
}
