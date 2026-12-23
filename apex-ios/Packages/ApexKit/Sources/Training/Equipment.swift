/// What an exercise is done with: All exercises' Equipment filter and New exercise's Equipment menu. The demo's
/// sample list (exercises-decisions, turn 7: "values can be defined by a config list later"). The database keeps its
/// raw value in lowercase with hyphens (`smith-machine`).
public enum Equipment: String, CaseIterable, Hashable, Sendable {
    case barbell, dumbbell, cable, machine, bodyweight, kettlebell
    /// The catalogue's eight (the catalogue page, 2026-12-22, "Properties").
    case smithMachine, trapBar, ezBar, landmine, sled, medicineBall, band, cardioMachine
    case other

    public var name: String {
        switch self {
        case .barbell: "Barbell"
        case .dumbbell: "Dumbbell"
        case .cable: "Cable"
        case .machine: "Machine"
        case .bodyweight: "Bodyweight"
        case .kettlebell: "Kettlebell"
        case .smithMachine: "Smith machine"
        case .trapBar: "Trap bar"
        case .ezBar: "EZ bar"
        case .landmine: "Landmine"
        case .sled: "Sled"
        case .medicineBall: "Medicine ball"
        case .band: "Band"
        case .cardioMachine: "Cardio machine"
        case .other: "Other"
        }
    }
}
