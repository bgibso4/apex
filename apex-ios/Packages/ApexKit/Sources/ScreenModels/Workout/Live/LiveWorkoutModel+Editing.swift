import Training

/// The live workout's second part: the set editor and the RPE row (APEX README, "Workout session, set editor",
/// "RPE row"). Each change is written as it happens, as every other is.
extension LiveWorkoutModel {
    // MARK: The set editor

    /// A tap on a set's weight or reps: the editor opens on its numbers.
    public func edit(_ exerciseID: Exercise.ID, set number: Int) {
        guard
            let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }),
            let row = entry.rows.first(where: { $0.number == number })
        else { return }
        editor = SetEditor(
            exerciseID: exerciseID, number: number, takesWeight: entry.exercise.takesWeight, values: row.values)
    }

    /// ✓: the numbers are kept for the set, or for every set of the exercise, each staying logged or not. A field
    /// that holds no number keeps nothing; a write that fails is said; either way the editor stays open.
    public func saveEdit() {
        guard
            let editor, editor.canKeep,
            let entry = workout.exercises.first(where: { $0.exercise.id == editor.exerciseID })
        else { return }
        let rows = editor.scope == .allSets ? entry.rows : entry.rows.filter { $0.number == editor.number }
        let values = Dictionary(uniqueKeysWithValues: rows.map { ($0.number, editor.applied(to: $0.values)) })
        guard write("Could not keep the set", { try storage.saveSets(exerciseID: editor.exerciseID, values) }) else {
            return
        }
        self.editor = nil
    }

    /// The close button, a swipe down or a tap outside: nothing is kept.
    public func cancelEdit() { editor = nil }

    // MARK: The RPE row

    /// A step of the RPE row: written as it is set (6 to 10).
    public func rate(_ exerciseID: Exercise.ID, rpe: Int) {
        guard workout.exercises.first(where: { $0.exercise.id == exerciseID })?.rpe != rpe else { return }
        if write("Could not rate the exercise", { try storage.rate(exerciseID: exerciseID, rpe: rpe) }) {
            felt(.rpeStep)
        }
    }

    /// The slider let go with a rating: the card closes, and the next opens: a superset's next member with a set
    /// left, else the first exercise not finished, else none (the live demo). Let go with none, it stays.
    public func ratingLetGo(_ exerciseID: Exercise.ID) {
        guard
            let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }), entry.rpe != nil,
            openExercise == exerciseID
        else { return }
        openExercise = entry.superset.flatMap(workout.openMember(ofSuperset:)) ?? workout.firstUnfinished
    }

    /// Every set logged and no rating yet: its card stays open on the RPE row.
    func isWaitingForRating(_ exerciseID: Exercise.ID) -> Bool {
        workout.exercises.first { $0.exercise.id == exerciseID }.map { $0.isFinished && $0.rpe == nil } ?? false
    }
}
