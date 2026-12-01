#if DEBUG
    /// What the device lab holds: one exhibit per kind of thing only a phone can judge. A new device check adds a
    /// case here and its screen in `Screens/Lab`.
    public nonisolated enum LabExhibit: String, CaseIterable, Sendable {
        case motion
        case press

        public var title: String {
            switch self {
            case .motion: "Motion"
            case .press: "Card press"
            }
        }

        /// One line on what the exhibit tries.
        public var summary: String {
            switch self {
            case .motion: "A row's snap back · a set's tick"
            case .press: "A tapped card · how deep, how long, how it comes in"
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
