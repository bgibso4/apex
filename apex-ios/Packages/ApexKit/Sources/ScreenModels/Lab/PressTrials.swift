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

    /// How a pressed card comes in. It always springs back with the snappy spring.
    public nonisolated enum PressIn: Int, CaseIterable, Comparable, Sendable {
        /// The snappy spring, both ways: in 150 ms it reaches about 98.1% of a 98% press.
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
