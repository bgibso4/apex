#if DEBUG
    /// One token value on trial in the device lab: the values to try, and the one being tried. A trial starts on the
    /// token's own value, which is always among the values offered.
    public nonisolated struct LabTrial: Sendable {
        /// The token's own value.
        public let token: Double
        /// The values to try: ascending, no repeats, the token's among them.
        public let options: [Double]
        public var tried: Double

        public init(token: Double, candidates: [Double]) {
            self.token = token
            options = Set(candidates).union([token]).sorted()
            tried = token
        }
    }

    extension LabTrial {
        /// Issue 93: the snappy spring's bounce, on SwiftUI's scale: 0 is no bounce, and at 1 a spring never settles,
        /// so 0.9 is as far as a trial can usefully go. The steps are wide on purpose: with the first, finer list
        /// (0.1 apart, up to 0.5) Ben saw barely any difference between neighbours on the phone. For reference, the
        /// demo's tick pop peaks at 114% of its size (`tickPop` in design/export/Workout Session Demo.dc.html), which
        /// a spring from nothing reaches near 0.47.
        public static func snappyBounce(token: Double) -> Self {
            Self(token: token, candidates: [0, 0.15, 0.3, 0.5, 0.7, 0.9])
        }
    }
#endif
