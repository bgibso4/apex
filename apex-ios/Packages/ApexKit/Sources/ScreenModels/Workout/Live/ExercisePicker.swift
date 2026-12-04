import Training

/// The live workout's sheet of exercises to pick from (plan 2026-12-02-live-card-actions, section 5), leaving out
/// the archived. Swap's ("Swap for today", the live demo's sheet with no suggestions and no reason yet) is All
/// exercises' list and search without those already in the workout, and swaps on a tap. Add exercise's is its own
/// list (`list`: the filter, the order and the README's rows, those already in the workout among them), and picks
/// a row, then places it with Do it next or Add to end.
public struct ExercisePicker: Equatable, Sendable {
    public enum Purpose: Equatable, Sendable {
        /// Swap the planned exercise for the one picked.
        case swap(Exercise)
        case add
    }

    public let purpose: Purpose
    let page: AllExercisesPage
    let excluded: Set<Exercise.ID>
    /// The planned exercises swapped out today, among `excluded`: Add exercise leaves them out of its list, since
    /// they are not in the workout and Undo swap brings them back.
    let swappedOut: Set<Exercise.ID>
    /// What is typed in the search field.
    public var search = ""
    /// Add exercise's filter, from its Filter page: it opens on all, and only it lights the button's dot.
    public var filter = ExerciseFilter()
    /// Add exercise's order, from its Filter page: it opens on Recent.
    public var order = Order.recent
    /// Add exercise's Filter page is pushed in the sheet.
    public var isFiltering = false
    /// Swap's reason, picked before the row and kept with the swap. Picked with `pickReason(_:)`.
    public private(set) var reason: SwapReason?
    /// Add exercise's row picked, waiting for its place. A second tap lets it go.
    public internal(set) var picked: Exercise.ID?

    init(
        _ purpose: Purpose,
        page: AllExercisesPage,
        excluding excluded: Set<Exercise.ID>,
        swappedOut: Set<Exercise.ID>
    ) {
        self.purpose = purpose
        self.page = page
        self.excluded = excluded.union(swappedOut)
        self.swappedOut = swappedOut
    }

    /// "Swap for today", "Add exercise".
    public var title: String {
        switch purpose {
        case .swap: "Swap for today"
        case .add: "Add exercise"
        }
    }

    /// Swap's line under the title: "Barbell Row stays in the program".
    public var line: String? {
        guard case .swap(let planned) = purpose else { return nil }
        return "\(planned.name) stays in the program"
    }

    /// The pill's words: the reason picked, or "Add reason" until one is.
    public var reasonLabel: String { reason?.title ?? "Add reason" }

    /// A reason from the pill's menu; picked again, it is cleared (the live demo's `swRsnItems`).
    public mutating func pickReason(_ picked: SwapReason) {
        reason = reason == picked ? nil : picked
    }

    /// The Filter page opens: the row picked is let go, as the demo's (`aFOpenT`).
    public mutating func openFilter() {
        picked = nil
        isFiltering = true
    }

    /// Swap's rows, A–Z under their letters, narrowed by the search.
    public var sections: [ExerciseSection] {
        page.sections(matching: search, filter: ExerciseFilter(), excluding: excluded)
    }
}
