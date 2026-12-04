/// History's quick pills, on one line under the search (history-decisions, "Search + quick pills"): one is on.
public nonisolated enum QuickPill: CaseIterable, Hashable, Sendable {
    case all, records, upper, lower, runs

    public var name: String {
        switch self {
        case .all: "All"
        case .records: "PRs"
        case .upper: "Upper"
        case .lower: "Lower"
        case .runs: "Runs"
        }
    }

    /// Whether `item` is listed with this pill on. Upper, Lower and Runs are the session's kind as its program
    /// states it; Runs also keeps a run's own row and a session with a run folded in (History Demo `:402`). A run
    /// row is never a PR, Upper or Lower.
    func keeps(_ item: HistoryItem) -> Bool {
        switch item {
        case .run: self == .all || self == .runs
        case .workout(let entry, let cardio):
            switch self {
            case .all: true
            case .records: !entry.summary.records.isEmpty
            case .upper: entry.session.kind == .upper
            case .lower: entry.session.kind == .lower
            case .runs: entry.session.kind == .run || !cardio.isEmpty
            }
        }
    }
}
