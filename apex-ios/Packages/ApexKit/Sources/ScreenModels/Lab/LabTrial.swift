#if DEBUG
    /// One token value on trial in the device lab: the values to try, and the one being tried. A trial starts on the
    /// token's own value, which is always among the values offered.
    public nonisolated struct LabTrial<Value: Comparable & Hashable & Sendable>: Sendable {
        /// The token's own value.
        public let token: Value
        /// The values to try: ascending, no repeats, the token's among them.
        public let options: [Value]
        public var tried: Value

        public init(token: Value, candidates: [Value]) {
            self.token = token
            options = Set(candidates).union([token]).sorted()
            tried = token
        }
    }

    nonisolated extension LabTrial where Value == Double {
        /// Issue 93: the snappy spring's bounce, on SwiftUI's scale: 0 is no bounce, and at 1 a spring never settles,
        /// so 0.9 is as far as a trial can usefully go. The steps are wide on purpose: with a first, finer list
        /// (0.1 apart, up to 0.5) Ben saw barely any difference between neighbours on the phone. He picked 0.3.
        public static func snappyBounce(token: Double) -> Self {
            Self(token: token, candidates: [0, 0.15, 0.3, 0.5, 0.7, 0.9])
        }

        /// How far a pressed card goes in, as a scale: the token's 98%, then deeper, 2 points at a time. On a card
        /// 362 pt wide, 98% moves each edge in by under 4 pt.
        public static func pressDepth(token: Double) -> Self {
            Self(token: token, candidates: [0.92, 0.94, 0.96, 0.98])
        }

        /// The least time a tapped card shows its press, in seconds. The tap's action never waits for it. Ben picked
        /// the longest, 350 ms, on 2026-12-01.
        public static func pressHold(token: Double) -> Self {
            Self(token: token, candidates: [0.15, 0.25, 0.35])
        }

        /// How bright a pressed card is drawn, as a multiple: 1 is not dimmed, as the app ships. 0.85 is what the
        /// design's own m11 tile draws while a card is held, under Press in as much as under Dim only. No token:
        /// the app left it out, and Ben kept it out on 2026-12-01.
        public static func pressDim(token: Double) -> Self {
            Self(token: token, candidates: [0.85, 0.7, 1])
        }
    }
#endif
