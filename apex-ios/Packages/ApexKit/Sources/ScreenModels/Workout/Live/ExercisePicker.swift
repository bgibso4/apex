import Training

/// The live workout's sheet of exercises to pick from (plan 2026-12-02-live-card-actions, section 5): All
/// exercises' list and search, leaving out the archived and those already in the workout. Swap's ("Swap for
/// today", the live demo's sheet with no suggestions and no reason: NEEDS BEN) swaps on a tap; Add exercise's picks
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
    /// What is typed in the search field.
    public var search = ""
    /// Add exercise's row picked, waiting for its place. A second tap lets it go.
    public internal(set) var picked: Exercise.ID?

    init(_ purpose: Purpose, page: AllExercisesPage, excluding excluded: Set<Exercise.ID>) {
        self.purpose = purpose
        self.page = page
        self.excluded = excluded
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

    /// The rows, A–Z under their letters, narrowed by the search.
    public var sections: [ExerciseSection] {
        page.sections(matching: search, filter: ExerciseFilter(), excluding: excluded)
    }

    /// The exercise of a row.
    func exercise(_ id: Exercise.ID) -> Exercise? { page.exercise(id) }
}
