import Training

/// All exercises' filter (exercises-decisions r8c): one pick in each of three rollers, nil for All. An exercise
/// passes when it passes all three (plan 2026-12-02-all-exercises, rule 5).
public struct ExerciseFilter: Hashable, Sendable {
    /// Lift type's two values beside All.
    public enum Kind: String, CaseIterable, Hashable, Sendable {
        case mainLift = "Main lift"
        case accessory = "Accessory"
    }

    public var bodyPart: BodyPart?
    public var equipment: Equipment?
    public var kind: Kind?

    public init(bodyPart: BodyPart? = nil, equipment: Equipment? = nil, kind: Kind? = nil) {
        self.bodyPart = bodyPart
        self.equipment = equipment
        self.kind = kind
    }

    /// The bar's filter button is blue with its dot while any roller is off All.
    public var isOn: Bool { self != Self() }

    /// Body part's roller, in the demo's order (`BODY`).
    public static let bodyParts: [BodyPart] = [.legs, .back, .chest, .shoulders, .arms, .core]

    func passes(_ exercise: Exercise, isMainLift: Bool) -> Bool {
        (bodyPart.map { exercise.bodyParts.contains($0) } ?? true)
            && (equipment.map { exercise.equipment == $0 } ?? true)
            && (kind.map { ($0 == .mainLift) == isMainLift } ?? true)
    }
}
