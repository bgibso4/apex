import Core

/// Swap's Suggested (APEX README, "Workout session, Swap": "Then the search, then Suggested … name, why it fits,
/// your last numbers and when"; a picked reason "reorders the suggestions"). The demo's four are hand-picked, so
/// the rule is the default of plan 1, decision 1 (seg5v), which Ben has not answered (issue 316):
/// - an exercise not archived, not in the workout, training every body part the planned one trains and no muscle
///   it does not ("Same muscles"), counted the same way (sets of reps, or timed sets). The demo stands a machine row in for Barbell Row, a main lift, so
///   "the same lift type" is how a set is counted, not Main lift or Accessory;
/// - ordered by the reason first, then the most recently done, never done last, then A–Z;
/// - at most four, cut after the reason's order, so a reason can bring one in.
package enum SwapSuggestions {
    /// An exercise that might stand in, with what the rule reads of it.
    package struct Candidate: Sendable {
        package let exercise: Exercise
        /// The last day it was logged; nil when never.
        package let lastDay: Day?
        package let isArchived: Bool

        package init(exercise: Exercise, lastDay: Day?, isArchived: Bool) {
            self.exercise = exercise
            self.lastDay = lastDay
            self.isArchived = isArchived
        }
    }

    /// The most Suggested lists.
    static let limit = 4

    /// What may stand in for `planned` today, in the order Suggested lists it.
    package static func suggested(
        for planned: Exercise,
        among candidates: [Candidate],
        excluding held: Set<Exercise.ID>,
        because reason: SwapReason?
    ) -> [Exercise] {
        let fitting = candidates.filter {
            !$0.isArchived && !held.contains($0.exercise.id) && $0.exercise.id != planned.id
                && !$0.exercise.muscles.isEmpty && $0.exercise.muscles.isSubset(of: planned.muscles)
                && $0.exercise.bodyParts == planned.bodyParts
                && ($0.exercise.timing == nil) == (planned.timing == nil)
        }
        let sorted = fitting.sorted {
            let (first, second) = (rank($0.exercise, for: planned, reason), rank($1.exercise, for: planned, reason))
            if first != second { return first < second }
            switch ($0.lastDay, $1.lastDay) {
            case let (one?, two?) where one != two: return one > two
            case (_?, nil): return true
            case (nil, _?): return false
            default: return $0.exercise.name.lowercased() < $1.exercise.name.lowercased()
            }
        }
        return sorted.prefix(limit).map(\.exercise)
    }

    /// Where the reason puts `exercise`, lower first: Machine busy, anything not on a machine; No equipment,
    /// bodyweight, then what does not need the planned one's equipment; It hurts, bodyweight and machines. Prefer
    /// another, or none, keeps the order.
    private static func rank(_ exercise: Exercise, for planned: Exercise, _ reason: SwapReason?) -> Int {
        switch reason {
        case .machineBusy:
            exercise.equipment == .machine ? 1 : 0
        case .noEquipment:
            exercise.equipment == .bodyweight ? 0 : exercise.equipment == planned.equipment ? 2 : 1
        case .itHurts:
            exercise.equipment == .bodyweight || exercise.equipment == .machine ? 0 : 1
        case .preferAnother, nil:
            0
        }
    }

    /// Why it fits, as the demo writes it: "Same muscles · dumbbells", "· nothing needed" for bodyweight; alone
    /// when its equipment says nothing (none, or Other).
    package static func whyItFits(_ exercise: Exercise) -> String {
        let with: String? =
            switch exercise.equipment {
            case .dumbbell: "dumbbells"
            case .bodyweight: "nothing needed"
            case .barbell, .cable, .machine, .kettlebell: exercise.equipment?.name.lowercased()
            case .other, nil: nil
            }
        return ["Same muscles", with].compactMap(\.self).joined(separator: " · ")
    }
}
