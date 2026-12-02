import Core
import Training

/// New exercise's "Already in your list" (r10a, r12a, 17a; plan 2026-12-02-all-exercises, rule 9): every exercise
/// whose name holds what is typed, archived ones included (turn 13), those starting with it first, then the most
/// recently logged, then the never logged, the archived last; three shown, then how many more.
public struct ExerciseMatches: Hashable, Sendable {
    /// One exercise that matches: its last day logged ("Mon", "Not logged yet") or, archived, the tag.
    public struct Match: Identifiable, Hashable, Sendable {
        public let id: Exercise.ID
        public let name: String
        public let line: String
        let lastDay: Day?
        let archivedOn: Day?
        public var isArchived: Bool { archivedOn != nil }
    }

    /// How many the list shows (r12a).
    private static let shownCount = 3

    public let shown: [Match]
    /// How many match beyond those shown.
    public let more: Int

    /// The helper line under the list (r12a, with the count); nil when none are left out.
    public var moreLine: String? { more > 0 ? "\(more) more. Keep typing to narrow it down." : nil }

    init(_ name: String, among all: [Match]) {
        let query = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else {
            shown = []
            more = 0
            return
        }
        let found = all.filter { $0.name.lowercased().contains(query) }
            .sorted { Self.comesFirst($0, $1, query: query) }
        shown = Array(found.prefix(Self.shownCount))
        more = max(0, found.count - Self.shownCount)
    }

    private static func comesFirst(_ lhs: Match, _ rhs: Match, query: String) -> Bool {
        let starts = (lhs.name.lowercased().hasPrefix(query), rhs.name.lowercased().hasPrefix(query))
        if starts.0 != starts.1 { return starts.0 }
        if lhs.isArchived != rhs.isArchived { return rhs.isArchived }
        switch (lhs.lastDay, rhs.lastDay) {
        case (let left?, let right?) where left != right: return left > right
        case (.some, nil): return true
        case (nil, .some): return false
        default: return (lhs.name.lowercased(), lhs.id) < (rhs.name.lowercased(), rhs.id)
        }
    }
}
