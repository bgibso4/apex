/// A part of the body an exercise trains: History's Body part filter (history-decisions, "Filter contents") and,
/// later, the summary's body part balance. The demo's six, in its order.
public enum BodyPart: String, CaseIterable, Hashable, Sendable {
    case chest, back, shoulders, arms, legs, core

    public var name: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
}
