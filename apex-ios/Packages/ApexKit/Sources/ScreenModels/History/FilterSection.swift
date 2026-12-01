import Training

/// A group of the filter sheet (history-decisions, "Filter sheet", 8c): one line (its title with a count, and a
/// chevron) that opens in place onto its options as pills. Body part is open to start; several can be open.
public nonisolated struct FilterSection: Identifiable, Equatable, Sendable {
    public enum Group: CaseIterable, Hashable, Sendable {
        case bodyPart, session, program, exercise

        var name: String {
            switch self {
            case .bodyPart: "Body part"
            case .session: "Session"
            case .program: "Program"
            case .exercise: "Exercise"
            }
        }
    }

    public struct Option: Identifiable, Equatable, Sendable {
        /// What it picks, within its group: a body part's or kind's name, a program's or exercise's id.
        public let id: String
        public let name: String
        public let isPicked: Bool
    }

    public let id: Group
    /// "Body part (1)", or the name alone with nothing picked.
    public let title: String
    public let options: [Option]
    public let isOpen: Bool

    init(_ group: Group, options: [Option], isOpen: Bool) {
        id = group
        let picked = options.filter(\.isPicked).count
        title = picked == 0 ? group.name : "\(group.name) (\(picked))"
        self.options = options
        self.isOpen = isOpen
    }
}
