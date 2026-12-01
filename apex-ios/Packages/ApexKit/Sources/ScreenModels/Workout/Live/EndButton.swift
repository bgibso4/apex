import Training

/// The one button at the foot of a part (APEX README, "end buttons"): it keeps its size in every state, and only
/// its fill and text change.
public nonisolated enum EndButton: Equatable, Sendable {
    /// Tonal until its part is done, then blue.
    case `continue`(isReady: Bool)
    /// Tonal with "· N left", blue, or moss.
    case finish(LiveWorkout.Finish)

    public var title: String {
        switch self {
        case .continue: "Continue"
        case .finish(.left(let count)): "Finish workout · \(count) left"
        case .finish: "Finish workout"
        }
    }
}
