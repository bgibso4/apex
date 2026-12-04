extension Program {
    /// The same program with each of its exercises as `edit` gives it: every session's, a superset's members
    /// included, and every main lift's. What the program asks of them stays. `ExerciseCatalog` lays Ben's edits of
    /// the built-in exercises over the programs with it.
    func replacingExercises(_ edit: (Exercise) -> Exercise) -> Program {
        Program(
            id: id,
            name: name,
            goal: goal,
            level: level,
            line: line,
            focus: focus,
            blocks: blocks,
            weekStart: weekStart,
            sessions: sessions.map { $0.replacingExercises(edit) },
            mainLifts: mainLifts.map { MainLift(edit($0.lift), weeks: $0.weeks) },
            accessoryCount: accessoryCount,
            rests: rests
        )
    }
}

extension Program.Session {
    fileprivate func replacingExercises(_ edit: (Exercise) -> Exercise) -> Program.Session {
        Program.Session(
            name,
            id: id,
            on: weekday,
            kind: kind,
            warmUp: warmUp,
            slots: slots.compactMap { slot in
                slot.compactMap { SessionExercise(edit($0.exercise), $0.plan, note: $0.note, perSide: $0.perSide) }
            },
            postWorkout: postWorkout
        )
    }
}
