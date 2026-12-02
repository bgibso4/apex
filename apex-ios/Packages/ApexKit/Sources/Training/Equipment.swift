/// What an exercise is done with: All exercises' Equipment filter and New exercise's Equipment menu. The demo's
/// sample list (exercises-decisions, turn 7: "values can be defined by a config list later"). Its raw value is
/// what the database keeps.
public enum Equipment: String, CaseIterable, Hashable, Sendable {
    case barbell, dumbbell, cable, machine, bodyweight, kettlebell, other

    public var name: String {
        switch self {
        case .barbell: "Barbell"
        case .dumbbell: "Dumbbell"
        case .cable: "Cable"
        case .machine: "Machine"
        case .bodyweight: "Bodyweight"
        case .kettlebell: "Kettlebell"
        case .other: "Other"
        }
    }
}
