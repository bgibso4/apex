import Training

extension ExerciseDetailModel {
    /// ••• Edit exercise: the sheet, on the exercise as the last read found it. ✓ keeps the form, closes the sheet
    /// and reads the page again, so its title, its line and its Note card are the edit's at once; a write that
    /// fails is said over the sheet, which stays.
    public func openEdit() {
        let program = source().active?.program
        let holds = program?.sessions.contains { $0.exercises.contains { $0.exercise.id == exercise.id } } ?? false
        let asAutomatic = Exercise(id: exercise.id, name: exercise.name, liftType: .automatic)
        let automatic = EditExerciseModel.Automatic(
            isMainLift: catalog?.isMainLift(asAutomatic, on: program) ?? false,
            program: holds ? program?.name : nil
        )
        editing = EditExerciseModel(exercise, automatic: automatic) { [weak self] fields in
            guard let self else { return nil }
            let failure = StorageFailure.writing("Edit exercise", logger: Self.logger) {
                try storage.edit(exercise.id, to: fields)
            }
            if failure == nil {
                editing = nil
                reload()
            }
            return failure
        }
    }
}
