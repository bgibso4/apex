import Training

/// Swap's Suggested (APEX README, "Workout session, Swap"; the live demo's `SUGG` rows): between the search and the
/// list, what may stand in for the planned exercise (`SwapSuggestions`, the rule), reordered by the reason picked.
/// While he types it is gone and the list under it is the search's, which covers every exercise (plan 1's
/// default, NEEDS BEN).
extension ExercisePicker {
    /// A row: the name, why it fits, and at the right its last numbers and when.
    public struct Suggestion: Identifiable, Hashable, Sendable {
        public let id: Exercise.ID
        public let name: String
        /// "Same muscles · dumbbells".
        public let why: String
        /// The first set of its last workout, "60 lb × 10"; "Never done".
        public let last: String
        /// "2 weeks ago"; nil when never done.
        public let when: String?
    }

    /// Swap's Suggested, in the reason's order (on an added exercise, as for no reason); empty for Add exercise and while the search holds anything.
    public var suggested: [Suggestion] {
        guard let planned = swapping, search.trimmingCharacters(in: .whitespaces).isEmpty else {
            return []
        }
        return SwapSuggestions.suggested(for: planned, among: page.candidates, excluding: excluded, because: reason)
            .compactMap { page.item($0.id) }
            .map { item in
                // Both sides from its last workout: with none, "Never done" and no when.
                let first = item.lastSets.first
                return Suggestion(
                    id: item.exercise.id,
                    name: item.exercise.name,
                    why: SwapSuggestions.whyItFits(item.exercise),
                    last: first.map { [weight($0), amount($0)].compactMap(\.self).joined(separator: " × ") }
                        ?? "Never done",
                    when: first == nil ? nil : item.lastDay.map { Self.ago(page.today.days(since: $0)) }
                )
            }
    }
}
