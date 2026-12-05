extension Exercise {
    /// The exercise as Ben saved it in Edit exercise: his name, muscles, equipment, lift type, step and note, over
    /// what the program wrote. Whether it takes a weight, its load and how it is timed stay the program's: the form has
    /// neither.
    func edited(by fields: ExerciseFields) -> Exercise {
        Exercise(
            id: id,
            name: fields.name,
            takesWeight: takesWeight,
            timing: timing,
            load: load,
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

    /// Whether the progression prompt treats it as an accessory (APEX README, the prompt's rule: "any exercise
    /// whose lift type works out to Accessory"): Main lift or Accessory from Edit exercise, whatever the program;
    /// Automatic is what the program it is done in wrote (`writtenAsOne`).
    package func isAccessory(writtenAsOne: Bool) -> Bool {
        switch liftType {
        case .mainLift: false
        case .accessory: true
        case .automatic, nil: writtenAsOne
        }
    }
}
