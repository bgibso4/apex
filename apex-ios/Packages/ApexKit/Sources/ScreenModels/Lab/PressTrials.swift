#if DEBUG
    /// The lab's Card press exhibit: what could make a tapped card's press seen on the phone. Each control starts on
    /// what the app ships (Ben, 2026-11-30: "pressing a card doesn't really give us anything"; he picked on
    /// 2026-12-01, design/README.md, "Decided on the phone").
    public nonisolated struct PressTrials: Sendable {
        /// How far it goes in (`motion.scale.card-press`).
        public var depth: LabTrial<Double>
        /// The least time it shows, in seconds (`motion.duration.press-hold`).
        public var hold: LabTrial<Double>
        /// How it comes in: at once, or with the snappy spring.
        public var comesIn: LabTrial<PressIn>
        /// How bright it is while pressed, as a multiple (no token: 1 is not dimmed).
        public var dim: LabTrial<Double>
        /// When it begins: when the finger lands, or when iOS says the card is pressed.
        public var starts: LabTrial<PressStart>

        /// Each parameter is what the app ships (`CardPressStyle.shippedTrials` gives them).
        public init(depth: Double, hold: Double, comesIn: PressIn, dim: Double, starts: PressStart) {
            self.depth = .pressDepth(token: depth)
            self.hold = .pressHold(token: hold)
            self.comesIn = LabTrial(token: comesIn, candidates: PressIn.allCases)
            self.dim = .pressDim(token: dim)
            self.starts = LabTrial(token: starts, candidates: PressStart.allCases)
        }
    }
#endif
