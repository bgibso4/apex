/// A muscle an exercise moves as a primary mover: what the Program summary's Body part balance counts under each
/// group (summary-decisions 3b, locked: "quads, glutes, hamstrings, calves; lats, upper and lower back; front, rear
/// and side delts; triceps, biceps"). Chest and Core are each one muscle of their own, as the demo draws them with
/// nothing under them. Adductors, Hip flexors and Forearms are what Ben's programs train that the locked list leaves
/// out (plan 2026-12-02-program-summary, NEEDS BEN 20). In each group's order, the locked list's.
public enum Muscle: String, CaseIterable, Hashable, Sendable {
    case quads, glutes, hamstrings, calves, adductors, hipFlexors
    case lats, upperBack, lowerBack
    case chest
    case frontDelts, rearDelts, sideDelts
    case triceps, biceps, forearms
    case core

    /// The group it sits under.
    public var bodyPart: BodyPart {
        switch self {
        case .quads, .glutes, .hamstrings, .calves, .adductors, .hipFlexors: .legs
        case .lats, .upperBack, .lowerBack: .back
        case .chest: .chest
        case .frontDelts, .rearDelts, .sideDelts: .shoulders
        case .triceps, .biceps, .forearms: .arms
        case .core: .core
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
        case .lats: "Lats"
        case .upperBack: "Upper back"
        case .lowerBack: "Lower back"
        case .chest: "Chest"
        case .frontDelts: "Front delts"
        case .rearDelts: "Rear delts"
        case .sideDelts: "Side delts"
        case .triceps: "Triceps"
        case .biceps: "Biceps"
        case .forearms: "Forearms"
        case .core: "Core"
        }
    }
}

extension BodyPart {
    /// The muscles under it, in their order. One, of its own name, for Chest and Core.
    public var muscles: [Muscle] { Muscle.allCases.filter { $0.bodyPart == self } }
}
