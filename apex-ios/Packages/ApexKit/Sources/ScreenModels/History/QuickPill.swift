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

    /// Whether `entry` is listed with this pill on. Upper, Lower and Runs are the session's kind as its program
    /// states it; with no cardio logged apart from a session yet, Runs is the run days.
    func keeps(_ entry: HistoryEntry) -> Bool {
        switch self {
        case .all: true
        case .records: !entry.summary.records.isEmpty
        case .upper: entry.session.kind == .upper
        case .lower: entry.session.kind == .lower
        case .runs: entry.session.kind == .run
        }
    }
}
