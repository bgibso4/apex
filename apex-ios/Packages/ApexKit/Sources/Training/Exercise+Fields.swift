extension Exercise {
    /// The exercise as Ben saved it in Edit exercise: his name, muscles, equipment, lift type, step and note, over
    /// what the program wrote. Whether it takes a weight and how it is timed stay the program's: the form has
    /// neither.
    func edited(by fields: ExerciseFields) -> Exercise {
        Exercise(
            id: id,
            name: fields.name,
            takesWeight: takesWeight,
            timing: timing,
            trains: fields.muscles,
            equipment: fields.equipment,
            liftType: fields.liftType,
            progressionStep: fields.progressionStep,
            note: fields.note
        )
    }

    /// What its form holds now: the start of Edit exercise.
    public var fields: ExerciseFields {
        ExerciseFields(
            name: name,
            muscles: muscles,
            equipment: equipment,
            liftType: liftType ?? .automatic,
            progressionStep: progressionStep,
            note: note
        )
    }
}
