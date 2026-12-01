#if DEBUG
    /// The lab's Card press exhibit: what could make a tapped card's press seen on the phone. Each control starts on
    /// what the app ships (Ben, 2026-11-30: "pressing a card doesn't really give us anything").
    public nonisolated struct PressTrials: Sendable {
        /// How far it goes in (`motion.scale.card-press`).
        public var depth: LabTrial<Double>
        /// The least time it shows, in seconds (`motion.duration.press-hold`).
        public var hold: LabTrial<Double>
        /// How it comes in: with the snappy spring, as it ships, or at once.
        public var comesIn: LabTrial<PressIn>
        /// How bright it is while pressed (no token: 1, not dimmed, as it ships).
        public var dim: LabTrial<Double>
        /// When it begins: when iOS says the card is pressed, as it ships, or when the finger lands.
        public var starts: LabTrial<PressStart>

        public init(depthToken: Double, holdToken: Double) {
            depth = .pressDepth(token: depthToken)
            hold = .pressHold(token: holdToken)
            comesIn = LabTrial(token: .spring, candidates: PressIn.allCases)
            dim = .pressDim()
            starts = LabTrial(token: .whenIOSSays, candidates: PressStart.allCases)
        }
    }
#endif
