/// An exercise's history for its records: the heaviest weight lifted for each exact number of reps, in pounds, over
/// every finished workout of any run (`WorkoutStorage.liftHistories(of:)`). For a number of reps the heaviest weight
/// is also the best est. 1RM, so this one table answers both kinds of PR.
public struct LiftHistory: Equatable, Sendable {
    public let heaviest: [Int: Double]

    public init(heaviest: [Int: Double]) {
        self.heaviest = heaviest
    }

    /// The best est. 1RM before, times 30 (`PersonalRecord.estimatedMaxScore`). Nil with no set.
    var estimatedMaxScore: Double? {
        heaviest.map { PersonalRecord.estimatedMaxScore(pounds: $0.value, reps: $0.key) }.max()
    }

    /// The record to beat for `count` reps: the heaviest weight of any set of `count` reps or more (a set counts
    /// for every count at or below its reps). Nil when no set reached that many.
    func heaviest(forAtLeast count: Int) -> Double? {
        heaviest.filter { $0.key >= count }.values.max()
    }
}
