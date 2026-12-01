/// A set that is a PR, and its kind (home-decisions, "App-wide · what counts as a PR", owner 2026-11-07: "two kinds
/// of PR only"). One logged working set of weight and reps is judged against the exercise's history before this
/// workout (`LiftHistory`); a record needs one to beat, so a first time sets none (plan 2026-12-01-workout-finishing,
/// rule 4).
public struct PersonalRecord: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        /// The set's est. 1RM, above the best before.
        case estimatedMax(Double)
        /// The heaviest weight for this many reps: the largest tracked count the set beat.
        case reps(Int, pounds: Double)

        /// "Est. 1RM PR", "5-rep record" (the live demo's Workout complete).
        public var name: String {
            switch self {
            case .estimatedMax: "Est. 1RM PR"
            case .reps(let count, _): "\(count)-rep record"
            }
        }

        /// The weight its row shows: the est. 1RM, or the set's weight.
        public var pounds: Double {
            switch self {
            case .estimatedMax(let pounds), .reps(_, let pounds): pounds
            }
        }
    }

    /// The set's number in its exercise.
    public let set: Int
    public let kind: Kind

    public init(set: Int, kind: Kind) {
        self.set = set
        self.kind = kind
    }

    /// The rep counts a rep record is kept for.
    static let trackedReps = [15, 12, 8, 5, 3, 1]

    /// Epley: weight × (1 + reps ÷ 30), the old app's (plan rule 2: the design names no formula).
    public static func estimatedMax(pounds: Double, reps: Int) -> Double {
        pounds * (1 + Double(reps) / 30)
    }

    /// The exercise's PR among `sets` (one exercise's, today's), judged against `history`: of the logged sets that
    /// set a record, the one with the best est. 1RM, the earliest on a tie (one tag per exercise, as the demo).
    public static func of(_ sets: [LoggedSet], history: LiftHistory?) -> Self? {
        guard let history else { return nil }
        let records = sets.sorted { $0.number < $1.number }.compactMap { record(of: $0, against: history) }
        return records.max { lhs, rhs in
            lhs.estimatedMax < rhs.estimatedMax
                || (lhs.estimatedMax == rhs.estimatedMax && lhs.record.set > rhs.record.set)
        }?.record
    }

    private static func record(of set: LoggedSet, against history: LiftHistory) -> (record: Self, estimatedMax: Double)?
    {
        guard set.isLogged, let pounds = set.values.pounds, let reps = set.values.reps, pounds > 0, reps > 0 else {
            return nil
        }
        let estimated = estimatedMax(pounds: pounds, reps: reps)
        if let best = history.estimatedMax, estimated > best {
            return (Self(set: set.number, kind: .estimatedMax(estimated)), estimated)
        }
        let beaten = trackedReps.first { count in
            count <= reps && history.heaviest(forAtLeast: count).map { pounds > $0 } == true
        }
        return beaten.map { (Self(set: set.number, kind: .reps($0, pounds: pounds)), estimated) }
    }
}
