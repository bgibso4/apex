/// What a superset's heading says at its right when no rest runs: "Round 2 of 3", then "✓ 3 rounds" in moss once
/// every round is logged (the live demo's superset).
public nonisolated struct RoundNote: Equatable, Sendable {
    public let text: String
    public let isDone: Bool
}
