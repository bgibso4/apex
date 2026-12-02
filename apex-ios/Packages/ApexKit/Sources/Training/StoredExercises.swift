import Core

/// What storage holds of exercises: the ones Ben added, and the day each archived exercise was archived, built-in
/// or added (exercises-decisions, turn 13: archived is "an object … not a flag").
public struct StoredExercises: Hashable, Sendable {
    /// By name, ignoring case, then by id.
    public let added: [Exercise]
    public let archived: [Exercise.ID: Day]

    public init(added: [Exercise] = [], archived: [Exercise.ID: Day] = [:]) {
        self.added = added
        self.archived = archived
    }
}
