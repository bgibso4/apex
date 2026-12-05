import Training

/// The one button at the foot of a part (APEX README, "end buttons"): it keeps its size in every state, and only
/// its fill and text change.
public nonisolated enum EndButton: Equatable, Sendable {
    /// Tonal until its part is done, then blue. `left`: the Exercises part's exercises with nothing logged, said
    /// after it as Finish workout's are (the live demo's `leftLabel`); always 0 on a protocol's part.
    case `continue`(isReady: Bool, left: Int)
    /// Tonal with "· N left", blue, or moss.
    case finish(LiveWorkout.Finish)

    public var title: String {
        switch self {
        case .continue: "Continue"
        case .finish: "Finish workout"
        }
    }

    /// "· 5 left" after the title while exercises have nothing logged, drawn quieter than it (the live demo's
    /// `leftLabel` and `afterLeft`, `#7C7E86`, 8 after the title). Nil otherwise.
    public var left: String? {
        switch self {
        case .continue(_, let count) where count > 0, .finish(.left(let count)): "· \(count) left"
        case .continue, .finish: nil
        }
    }
}
