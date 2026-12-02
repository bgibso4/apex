#if DEBUG
    /// What the device lab holds: one exhibit per kind of thing only a phone can judge. A new device check adds a
    /// case here and its screen in `Screens/Lab`.
    public nonisolated enum LabExhibit: String, CaseIterable, Sendable {
        case motion
        case press
        case haptics
        case history
        case charts
        case oldRecords = "old-records"

        public var title: String {
            switch self {
            case .motion: "Motion"
            case .press: "Card press"
            case .haptics: "Haptics"
            case .history: "Sample history"
            case .charts: "Charts"
            case .oldRecords: "Old records"
            }
        }

        /// One line on what the exhibit tries.
        public var summary: String {
            switch self {
            case .motion: "A row's snap back · a set's tick"
            case .press: "A tapped card · how deep, how long, how it comes in"
            case .haptics: "The live workout's nine moments · which tap, or none"
            case .history: "Weeks of Pillars done, to fill APEX Dev · or empty it"
            case .charts: "Training's bars and line, drawn · 6M to 1Y"
            case .oldRecords: "The old app's database file, brought over into an empty APEX Dev"
            }
        }

        /// The launch state that opens the lab at this exhibit: `make run STATE=lab.motion`.
        public var stateName: String { "lab.\(rawValue)" }

        public init?(stateName: String) {
            guard let exhibit = Self.allCases.first(where: { $0.stateName == stateName }) else { return nil }
            self = exhibit
        }
    }
#endif
