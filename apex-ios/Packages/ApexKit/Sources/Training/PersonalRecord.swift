/// A set that is a PR, and its kind (home-decisions, "App-wide · what counts as a PR", owner 2026-11-07: "two kinds
/// of PR only"): Workout complete names it ("Est. 1RM PR · 209 lb", "5-rep record · 45 lb"). One logged working set of weight and reps is judged against the exercise's history before this
/// workout (`LiftHistory`); a record needs one to beat, so a first time sets none (plan 2026-12-01-workout-finishing,
/// rule 4).
public struct PersonalRecord: Equatable, Sendable {
    /// What the set beat (plan 2026-12-01-workout-finishing, rule 6).
    public enum Kind: Equatable, Sendable {
        /// The est. 1RM before: the set's est. 1RM, unrounded.
        case estimatedMax(pounds: Double)
        /// Not the est. 1RM, the heaviest for `count` reps: the largest tracked count it beat, and its weight, with
        /// the kilograms it was typed in, if it was (shown as typed, issue 262, 4).
        case reps(Int, pounds: Double, kilograms: Double? = nil)
    }

    /// The set's number in its exercise.
    public let set: Int
    public let kind: Kind
    /// The record it beat, in pounds: the est. 1RM before, unrounded, or the heaviest for the count. A record always
    /// has one, as a first time sets none.
    public let beaten: Double

    public init(set: Int, kind: Kind, beaten: Double) {
        self.set = set
        self.kind = kind
        self.beaten = beaten
    }

    /// The rep counts a rep record is kept for.
    package static let trackedReps = [15, 12, 8, 5, 3, 1]

    /// Epley's est. 1RM, weight × (1 + reps ÷ 30) (plan rule 2: the old app's; the design names no formula), times
    /// 30: weight × (30 + reps). Compared this way, never divided: two equal est. 1RMs (175 × 2 and 160 × 5) are
    /// equal here, where a `Double` rounds the divided ones apart (the review of #166).
    package static func estimatedMaxScore(pounds: Double, reps: Int) -> Double {
        pounds * Double(30 + reps)
    }

    /// The exercise's PR among `sets` (one exercise's, today's), judged against `history`: of the logged sets that
    /// set a record, the one with the best est. 1RM, the earliest on a tie (one tag per exercise, as the demo).
    public static func of(_ sets: [LoggedSet], history: LiftHistory?) -> Self? {
        guard let history else { return nil }
        let records = sets.sorted { $0.number < $1.number }.compactMap { record(of: $0, against: history) }
        return records.max { lhs, rhs in
            lhs.score < rhs.score || (lhs.score == rhs.score && lhs.record.set > rhs.record.set)
        }?.record
    }

    private static func record(of set: LoggedSet, against history: LiftHistory) -> (record: Self, score: Double)? {
        guard set.isLogged, let pounds = set.values.pounds, let reps = set.values.reps, pounds > 0, reps > 0 else {
            return nil
        }
        let score = estimatedMaxScore(pounds: pounds, reps: reps)
        if let before = history.estimatedMaxScore, score > before {
            return (Self(set: set.number, kind: .estimatedMax(pounds: score / 30), beaten: before / 30), score)
        }
        // `trackedReps` runs from the largest count down: the first beaten names the record.
        for count in trackedReps where count <= reps {
            if let before = history.heaviest(forAtLeast: count), pounds > before {
                let kind = Kind.reps(count, pounds: pounds, kilograms: set.values.kilograms)
                return (Self(set: set.number, kind: kind, beaten: before), score)
            }
        }
        return nil
    }
}
