/// An exercise's history for its records: the heaviest weight lifted for each exact number of reps, in pounds, over
/// every finished workout of any run (`WorkoutStorage.liftHistories(of:)`). For a number of reps the heaviest weight
/// is also the best est. 1RM, so this one table answers both kinds of PR.
public struct LiftHistory: Equatable, Sendable {
    public let heaviest: [Int: Double]

    public init(heaviest: [Int: Double]) {
        self.heaviest = heaviest
    }

    /// The history of `sets` alone (one exercise's). Nil when none of them is a logged set of weight and reps.
    public static func of(_ sets: [LoggedSet]) -> Self? {
        let grown = Self(heaviest: [:]).adding(sets)
        return grown.heaviest.isEmpty ? nil : grown
    }

    /// This history and `sets` (one exercise's): History judges each workout against the ones before it, one at a
    /// time. Counts the sets the store's read counts: logged, with weight and reps above nothing.
    public func adding(_ sets: [LoggedSet]) -> Self {
        var heaviest = self.heaviest
        for set in sets where set.isLogged {
            guard let pounds = set.values.pounds, let reps = set.values.reps, pounds > 0, reps > 0 else { continue }
            heaviest[reps] = max(heaviest[reps] ?? 0, pounds)
        }
        return Self(heaviest: heaviest)
    }

    /// The best est. 1RM before, times 30 (`PersonalRecord.estimatedMaxScore`). Nil with no set.
    var estimatedMaxScore: Double? {
        heaviest.map { PersonalRecord.estimatedMaxScore(pounds: $0.value, reps: $0.key) }.max()
    }

    /// The best est. 1RM before (Epley's), in pounds, unrounded: what an est. 1RM PR's gain is counted from. Nil
    /// with no set.
    public var estimatedMax: Double? { estimatedMaxScore.map { $0 / 30 } }

    /// The record to beat for `count` reps: the heaviest weight of any set of `count` reps or more (a set counts
    /// for every count at or below its reps). Nil when no set reached that many.
    func heaviest(forAtLeast count: Int) -> Double? {
        heaviest.filter { $0.key >= count }.values.max()
    }
}
