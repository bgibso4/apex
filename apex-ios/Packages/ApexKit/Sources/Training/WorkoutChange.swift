/// An exercise a workout holds that its session does not plan as it is: one that stands in for a planned exercise
/// (Swap), or one added (Add exercise). Kept with the workout (migration `v17`, `workout_change`) and read with it
/// (`WorkoutRecord.changes`).
public struct WorkoutChange: Equatable, Sendable {
    /// The exercise done.
    public let exerciseID: Exercise.ID
    /// The planned exercise it stands in for; nil for one added.
    public let replaces: Exercise.ID?
    /// The exercise itself when Ben made it in New exercise (the `exercise` table); nil for a built-in one, which a
    /// program holds.
    public let stored: Exercise?

    public init(exerciseID: Exercise.ID, replaces: Exercise.ID?, stored: Exercise? = nil) {
        self.exerciseID = exerciseID
        self.replaces = replaces
        self.stored = stored
    }
}
