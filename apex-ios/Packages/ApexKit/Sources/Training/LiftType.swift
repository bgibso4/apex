/// What New exercise's Lift type says of an exercise Ben adds (exercises-decisions, r9a): Automatic is "Main lift
/// if your program includes it; otherwise an accessory." Its raw value is what the database keeps.
public enum LiftType: String, CaseIterable, Hashable, Sendable {
    case automatic
    case mainLift = "main-lift"
    case accessory
}
