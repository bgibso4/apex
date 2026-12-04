import Training

/// What the filter sheet has picked (history-decisions, "Filter contents"): picks inside a group widen the list
/// (OR), picks across groups narrow it (AND).
public nonisolated struct HistoryFilter: Equatable, Sendable {
    public var bodyParts: Set<BodyPart> = []
    public var kinds: Set<SessionKind> = []
    public var programs: Set<Program.ID> = []
    public var exercises: Set<Exercise.ID> = []

    public init() {}

    /// How many options are picked: Reset (2), and the dot on the filter button when above none.
    public var count: Int { bodyParts.count + kinds.count + programs.count + exercises.count }

    /// Nothing is picked.
    public var isEmpty: Bool { bodyParts.isEmpty && kinds.isEmpty && programs.isEmpty && exercises.isEmpty }

    /// Whether `item` passes the picks. A run's own row has no body part, session or exercise, so a pick in those
    /// drops it; Program keeps it by the program run it is grouped in (History Demo `:403–406`).
    func keeps(_ item: HistoryItem) -> Bool {
        switch item {
        case .workout(let entry, _): keeps(entry)
        case .run(_, let place):
            bodyParts.isEmpty && kinds.isEmpty && exercises.isEmpty
                && (programs.isEmpty || place.map { programs.contains($0.program.id) } == true)
        }
    }

    private func keeps(_ entry: HistoryEntry) -> Bool {
        let trained = entry.trained
        return (bodyParts.isEmpty || trained.contains { !$0.bodyParts.isDisjoint(with: bodyParts) })
            && (kinds.isEmpty || entry.session.kind.map(kinds.contains) == true)
            && (programs.isEmpty || entry.ofRun.map { programs.contains($0.program.id) } == true)
            && (exercises.isEmpty || trained.contains { exercises.contains($0.id) })
    }
}
