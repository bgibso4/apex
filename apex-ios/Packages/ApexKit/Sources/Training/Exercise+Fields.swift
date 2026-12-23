extension Exercise {
    /// The exercise as Ben saved it in Edit exercise: his name, muscles, equipment, lift type, step and note, over
    /// what the program wrote; how it is counted and its weight too, where he picked them, else the library's.
    func edited(by fields: ExerciseFields) -> Exercise {
        Exercise(
            id: id,
            name: fields.name,
            countedBy: fields.countedBy ?? countedBy,
            weight: fields.weight ?? weight,
            trains: fields.muscles,
            equipment: fields.equipment,
            liftType: fields.liftType,
            progressionStep: fields.progressionStep,
            note: fields.note
        )
    }

    /// What its form holds now, how it is counted and its weight with the rest: the start of Edit exercise for one
    /// Ben added. A built-in's start says only what he picked of those two (`ExerciseCatalog.fields(of:)`).
    public var fields: ExerciseFields { fields(countedBy: countedBy, weight: weight) }

    /// What its form holds now, with `countedBy` and `weight` for those two picks.
    func fields(countedBy: CountedBy?, weight: Weight?) -> ExerciseFields {
        ExerciseFields(
            name: name,
            muscles: muscles,
            equipment: equipment,
            liftType: liftType ?? .automatic,
            progressionStep: progressionStep,
            note: note,
            countedBy: countedBy,
            weight: weight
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
