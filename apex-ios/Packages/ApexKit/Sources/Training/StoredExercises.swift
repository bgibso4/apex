import Core

/// What storage holds of exercises: the ones Ben added, the built-in ones he edited, and the day each archived exercise was archived, built-in
/// or added (exercises-decisions, turn 13: archived is "an object … not a flag").
public struct StoredExercises: Hashable, Sendable {
    /// By name, ignoring case, then by id.
    public let added: [Exercise]
    public let archived: [Exercise.ID: Day]
    /// Each built-in exercise Ben edited, as he saved it (Edit exercise): the catalog lays it over the program's.
    public let edited: [Exercise.ID: ExerciseFields]

    public init(
        added: [Exercise] = [], archived: [Exercise.ID: Day] = [:], edited: [Exercise.ID: ExerciseFields] = [:]
    ) {
        self.added = added
        self.archived = archived
        self.edited = edited
    }
}
