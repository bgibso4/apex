import Testing
import Training

extension Exercise {
    /// The sample programs' exercise `id`, as the screens name it: what a row that opens Exercise detail carries.
    static func sample(_ id: Exercise.ID) throws -> Exercise {
        try #require(ExerciseCatalog(programs: Program.samples, stored: StoredExercises()).exercise(id))
    }
}
