/// A part of the body an exercise trains, the group its muscles sit under (`Muscle.bodyPart`): History's Body part
/// filter (history-decisions, "Filter contents") and the summary's Body part balance. The demo's six, in its order.
public enum BodyPart: String, CaseIterable, Hashable, Sendable {
    case chest, back, shoulders, arms, legs, core

    public var name: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
}
