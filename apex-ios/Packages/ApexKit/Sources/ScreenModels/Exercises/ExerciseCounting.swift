import Training

/// Counted by's four segments in New exercise and Edit exercise (the exercise form page, 2026-12-23, A): what a set
/// row's second column counts. Time is one segment whatever its clock.
public enum ExerciseCounting: CaseIterable, Hashable, Sendable {
    case reps
    case time
    case distance
    case rounds

    init(_ countedBy: Exercise.CountedBy) {
        self =
            switch countedBy {
            case .reps: .reps
            case .time: .time
            case .distance: .distance
            case .round: .rounds
            }
    }

    public var title: String {
        switch self {
        case .reps: "Reps"
        case .time: "Time"
        case .distance: "Distance"
        case .rounds: "Rounds"
        }
    }

    /// The set row's heading for it, as the card writes it (Ben's METERS heading of 2026-12-01).
    var heading: String {
        switch self {
        case .reps: "REPS"
        case .time: "TIME"
        case .distance: "METERS"
        case .rounds: "ROUNDS"
        }
    }
}
