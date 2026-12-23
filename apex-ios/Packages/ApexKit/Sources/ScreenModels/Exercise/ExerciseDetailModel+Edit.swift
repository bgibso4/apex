import Training

extension ExerciseDetailModel {
    /// ••• Edit exercise: the sheet, on the exercise as the last read found it. ✓ keeps the form, closes the sheet
    /// and reads the page again, so its title, its line and its Note card are the edit's at once; a write that
    /// fails is said over the sheet, which stays.
    /// Opens on Ben's own picks of how it is counted and its weight, never the library's: a save keeps "as the
    /// library says". With no catalog (a failed read) it does not open.
    public func openEdit() {
        guard let catalog else { return }
        let decided = catalog.automatic(exercise.id, on: source().active?.program)
        let automatic = EditExerciseModel.Automatic(isMainLift: decided.isMainLift, program: decided.decidedBy?.name)
        editing = EditExerciseModel(
            catalog.fields(of: exercise),
            library: catalog.library(exercise.id),
            automatic: automatic,
            measures: storage.readMeasures(logger: Self.logger)
        ) { [weak self] fields in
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
