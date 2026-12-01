/// The parts of a live workout, as tabs across its top (APEX README, Workout session): a part the session does not
/// have gets no tab, and with only exercises there are none.
public nonisolated enum WorkoutPart: Hashable, Sendable {
    case warmUp
    case exercises
    case postWorkout

    public var title: String {
        switch self {
        case .warmUp: "Warm-up"
        case .exercises: "Exercises"
        case .postWorkout: "Post-workout"
        }
    }
}
