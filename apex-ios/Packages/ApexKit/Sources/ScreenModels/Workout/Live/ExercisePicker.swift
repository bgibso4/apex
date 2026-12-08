import Training

/// The live workout's sheet of exercises to pick from (plan 2026-12-02-live-card-actions, section 5), leaving out
/// the archived. Both list Add exercise's flat rows (`list`: the filter, the order and the README's rows). Swap's
/// ("Swap for today", the live demo's sheet) has its reason and Suggested (`ExercisePicker+Suggested.swift`) above
/// them, lists them A to Z under their letters with no filter and without those already in the workout (Ben,
/// 2026-12-05: "Flat rows"; 2026-12-07: "do alphabetical like we were"), and swaps on a tap. Add exercise's lists those already in the workout too, dimmed, picks a row,
/// then places it with Do it next or Add to end.
public struct ExercisePicker: Equatable, Sendable {
    public enum Purpose: Equatable, Sendable {
        /// Swap the planned exercise for the one picked.
        case swap(Exercise)
        /// Swap on an exercise Ben added (every one of a workout without a program): the one picked takes its place
        /// and it leaves the workout. Nothing planned stands behind it, so there is nothing to undo and no reason.
        case replace(Exercise)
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
    /// The list's order. Add exercise's opens on Recent and changes on its Filter page; Swap's is A to Z, a label per
    /// letter, and has no Filter page (Ben, 2026-12-07: "maybe not do recent and ... do alphabetical like we were").
    public var order: Order
    /// Add exercise's Filter page is pushed in the sheet.
    public var isFiltering = false
    /// Swap's reason, picked before the row and kept with the swap. Picked with `pickReason(_:)`; carried over when
    /// the list is read again after New exercise (`LiveWorkoutModel+NewExercise.swift`).
    public internal(set) var reason: SwapReason?
    /// Add exercise's row picked, waiting for its place. A second tap lets it go.
    public internal(set) var picked: Exercise.ID?
    /// The exercise New exercise came back with: the one made there (tagged "New", n-a-saved), or a match picked
    /// there. Add exercise lists it first, past the filter but not the search.
    public internal(set) var brought: Exercise.ID?
    /// `brought` was made there.
    public internal(set) var broughtIsNew = false
    /// Whether a pick asks where it goes, Do it next or Add to end. Not while the workout is empty: both mean the
    /// same, so one Add places it (mock 3 of a workout without a program).
    public let asksWhere: Bool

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
        order = purpose == .add ? .recent : .aToZ
        asksWhere = !(excluded.isEmpty && swappedOut.isEmpty)
    }

    /// "Swap for today", "Add exercise".
    public var title: String {
        switch purpose {
        case .swap, .replace: "Swap for today"
        case .add: "Add exercise"
        }
    }

    /// Swap's line under the title: "Barbell Row stays in the program"; on an added exercise, which no program
    /// holds, "Back Squat leaves this workout" (the lead's words, NEEDS BEN).
    public var line: String? {
        switch purpose {
        case .swap(let planned): "\(planned.name) stays in the program"
        case .replace(let added): "\(added.name) leaves this workout"
        case .add: nil
        }
    }

    /// The exercise Swap stands another in for, planned or added; nil for Add exercise.
    var swapping: Exercise? {
        switch purpose {
        case .swap(let exercise), .replace(let exercise): exercise
        case .add: nil
        }
    }

    /// Swap of a planned exercise asks why (the Add reason pill); a swap on an added one has no reason to keep.
    public var takesReason: Bool {
        if case .swap = purpose { return true }
        return false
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

    /// The search, trimmed, while nothing matches it: the row offering New exercise with that name (Ben's pick C,
    /// 2026-12-04: "C, on no match, with the form"). Only then: while a row matches, he types on (the mock's rule).
    public var newExerciseName: String? {
        let name = search.trimmingCharacters(in: .whitespaces)
        let matches = list.contains { !$0.rows.isEmpty }
        return name.isEmpty || matches ? nil : name
    }
}
