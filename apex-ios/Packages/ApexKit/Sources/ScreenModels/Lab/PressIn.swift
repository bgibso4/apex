#if DEBUG
    /// How a pressed card comes in. It always springs back with the snappy spring.
    public nonisolated enum PressIn: Int, CaseIterable, Comparable, Sendable {
        /// The snappy spring, both ways: in 150 ms a 98% press had come in only to about 98.1%.
        case spring
        /// The whole depth in the first frame.
        case snaps

        public var title: String {
            switch self {
            case .spring: "Spring"
            case .snaps: "Snaps"
            }
        }

        public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
    }
#endif
