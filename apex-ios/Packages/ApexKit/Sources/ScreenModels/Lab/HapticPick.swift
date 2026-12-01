#if DEBUG
    /// What a moment of the workout could play, one candidate of the Haptics exhibit. The order is the pickers'.
    public nonisolated enum HapticPick: Int, CaseIterable, Comparable, Sendable {
        case none
        case selection
        case light
        case medium
        case firm
        case heavy
        case success
        /// A PR: success in place of the set's own tap.
        case successInstead
        /// A PR: the set's own tap, then success as the PR tag follows it.
        case setTapThenSuccess

        public var title: String {
            switch self {
            case .none: "None"
            case .selection: "Selection"
            case .light: "Light"
            case .medium: "Medium"
            case .firm: "Firm"
            case .heavy: "Heavy"
            case .success: "Success"
            case .successInstead: "Success only"
            case .setTapThenSuccess: "Tap + success"
            }
        }

        public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
    }
#endif
