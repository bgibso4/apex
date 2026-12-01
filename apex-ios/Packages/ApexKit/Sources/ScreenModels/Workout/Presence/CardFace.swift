import Foundation

/// The lock-screen card's big place, layout 5 (issue 153): the rest counting down, the rest over and counting up,
/// the next set's weight between sets, or nothing once every set is logged.
public nonisolated enum CardFace: Hashable, Sendable {
    /// "Rest" over the countdown, blue.
    case resting(until: Date)
    /// "Rest over" over "+0:23" counting up, moss.
    case restOver(since: Date)
    /// "Set 3 of 4" over the next set's weight, white.
    case set(label: String, big: String)
    /// Every set logged: the label alone.
    case allLogged

    /// The label over the big place.
    public var label: String {
        switch self {
        case .resting: "Rest"
        case .restOver: "Rest over"
        case .set(let label, _): label
        case .allLogged: "All sets logged"
        }
    }
}
