/// A muscle an exercise moves as a primary mover: what the Program summary's Body part balance counts under each
/// group (summary-decisions 3b, locked: "quads, glutes, hamstrings, calves; lats, upper and lower back; front, rear
/// and side delts; triceps, biceps"). Chest is one muscle of its own, and Core was until Obliques, as the demo
/// draws them with nothing under them. Adductors, Hip flexors and Forearms are what Ben's programs train that the
/// locked list leaves out (plan 2026-12-02-program-summary, NEEDS BEN 20). Shins, Neck, Rotator cuff and Obliques
/// are the catalogue's, each last in its group (the catalogue page, 2026-12-22, "Properties"). In each group's
/// order, the locked list's.
public enum Muscle: String, CaseIterable, Hashable, Sendable {
    case quads, glutes, hamstrings, calves, adductors, hipFlexors, shins
    case lats, upperBack, lowerBack, neck
    case chest
    case frontDelts, rearDelts, sideDelts, rotatorCuff
    case triceps, biceps, forearms
    case core, obliques

    /// The group it sits under.
    public var bodyPart: BodyPart {
        switch self {
        case .quads, .glutes, .hamstrings, .calves, .adductors, .hipFlexors, .shins: .legs
        case .lats, .upperBack, .lowerBack, .neck: .back
        case .chest: .chest
        case .frontDelts, .rearDelts, .sideDelts, .rotatorCuff: .shoulders
        case .triceps, .biceps, .forearms: .arms
        case .core, .obliques: .core
        }
    }

    public var name: String {
        switch self {
        case .quads: "Quads"
        case .glutes: "Glutes"
        case .hamstrings: "Hamstrings"
        case .calves: "Calves"
        case .adductors: "Adductors"
        case .hipFlexors: "Hip flexors"
        case .shins: "Shins"
        case .lats: "Lats"
        case .upperBack: "Upper back"
        case .lowerBack: "Lower back"
        case .neck: "Neck"
        case .chest: "Chest"
        case .frontDelts: "Front delts"
        case .rearDelts: "Rear delts"
        case .sideDelts: "Side delts"
        case .rotatorCuff: "Rotator cuff"
        case .triceps: "Triceps"
        case .biceps: "Biceps"
        case .forearms: "Forearms"
        case .core: "Core"
        case .obliques: "Obliques"
        }
    }
}

extension BodyPart {
    /// The muscles under it, in their order. One, of its own name, for Chest; Core and Obliques for Core.
    public var muscles: [Muscle] { Muscle.allCases.filter { $0.bodyPart == self } }
}
