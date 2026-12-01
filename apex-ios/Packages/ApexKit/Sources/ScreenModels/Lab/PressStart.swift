#if DEBUG
    /// When a pressed card begins to show it.
    public nonisolated enum PressStart: Int, CaseIterable, Comparable, Sendable {
        /// When iOS says the card is pressed: inside a scroll view, for a quick tap, as the finger lifts.
        case whenIOSSays
        /// When the finger lands, through a touch probe of the card's own. A scroll that starts on the card lets go
        /// once the finger has moved 10 pt.
        case whenFingerLands

        public var title: String {
            switch self {
            case .whenIOSSays: "When iOS says"
            case .whenFingerLands: "On touch"
            }
        }

        public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
    }
#endif
