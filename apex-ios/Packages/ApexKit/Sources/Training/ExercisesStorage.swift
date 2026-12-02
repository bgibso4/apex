import Core

/// What All exercises needs from storage: the exercises Ben added and the archived ones, in one read, and the
/// writes of New exercise, Archive and Unarchive. The contract is the domain's: the app's database implements it.
public protocol ExercisesStorage {
    func exercises() throws -> StoredExercises

    /// Keeps `exercise` under a new id, which it returns. Throws, writing nothing, for a name of only spaces or a
    /// progression step other than 2.5, 5 or 10.
    @discardableResult
    func add(_ exercise: NewExercise) throws -> Exercise.ID

    // periphery:ignore - Exercise detail's ••• Archive calls it (segment 13, its menu's pull request)
    /// Archives the exercise `id` on `day`. Archiving one already archived changes nothing.
    func archive(_ id: Exercise.ID, on day: Day) throws

    /// Brings the exercise `id` back. One not archived changes nothing.
    func unarchive(_ id: Exercise.ID) throws
}
