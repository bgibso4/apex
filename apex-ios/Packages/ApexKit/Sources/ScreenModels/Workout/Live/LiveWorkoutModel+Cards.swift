import Training

/// Opening and closing an exercise's card, and the progression prompt under its RPE row (APEX README, "Workout
/// session, progression prompt", "when the progression prompt shows"; plan 2026-12-01-workout-finishing, 6c).
extension LiveWorkoutModel {
    /// "Pillars · Week 3": the program and the week, over the session's name. "Without a program" without one.
    public var eyebrow: String {
        guard let program, let place = record.place else { return WithoutProgram.line }
        return "\(program.name) · Week \(place.week)"
    }

    /// "1 of 6 exercises": finished of all, each member of a superset one. "0 exercises" while there are none
    /// (mock 2a of a workout without a program).
    public var count: String {
        isEmpty ? "0 exercises" : "\(workout.finishedCount) of \(workout.exercises.count) exercises"
    }

    /// A workout without a program with nothing in it yet: the Exercises part is its empty card, and it cannot be
    /// finished. A program's session that plans nothing is not this: it is finished as planned.
    public var isEmpty: Bool { program == nil && workout.exercises.isEmpty }

    /// The end button can be tapped: not while Edit sets is open (it is kept or closed first), and not while the
    /// workout is empty, which would keep a workout with nothing in it (••• › Discard workout leaves it instead).
    public var canEnd: Bool { !isEmpty && !isEditingSets && !isReordering }

    /// What the lock-screen card and the rest-over banner say (`WorkoutPresence`).
    public var glance: WorkoutGlance {
        WorkoutGlance(session: session, record: record, workout: workout, measures: measures)
    }

    /// The exercises' cards, in the session's order, with the place of the superset each is a member of.
    public var cards: [(card: ExerciseCard, superset: Int?)] {
        // In Edit sets, the workout as ✓ would keep it.
        let shown = shownWorkout
        return shown.exercises.map {
            let note = record.notes.read($0.exercise.id)
            return (ExerciseCard($0, running: shown.running, note: note, measures: measures), $0.superset)
        }
    }

    /// A closed exercise's row opens its card, and the card that was open closes. A finished one opens too: it is
    /// not locked (workout-notes).
    public func open(_ exerciseID: Exercise.ID) {
        guard openExercise != exerciseID else { return }
        leaveOpenCard()
        openExercise = exerciseID
    }

    /// The open card's name row closes it, leaving none open (Ben in the gym, 2026-12-01). Another's does nothing.
    public func close(_ exerciseID: Exercise.ID) {
        guard openExercise == exerciseID else { return }
        leaveOpenCard()
        openExercise = nil
    }

    /// The open card is left by a tap: a progression prompt it shows unanswered is answered ✕, so it is not asked
    /// again that session (APEX README: "Leaving the prompt unanswered counts as ✕").
    private func leaveOpenCard() {
        guard let id = openExercise, let offer = workout.exercises.first(where: { $0.exercise.id == id })?.asked
        else { return }
        write("Could not keep your answer") {
            try storage.answer(exerciseID: id, ProgressionAnswer(offer, taken: false))
        }
    }

    // MARK: The progression prompt

    /// ✓ or ✕ on the prompt: his answer is kept, and the card closes as the demo's does (`closeIncline`). ✓ sets
    /// next session's weight and changes nothing today.
    public func answer(_ exerciseID: Exercise.ID, taken: Bool) {
        guard let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }), let offer = entry.asked
        else { return }
        let kept = write("Could not keep your answer") {
            try storage.answer(exerciseID: exerciseID, ProgressionAnswer(offer, taken: taken))
        }
        guard kept, openExercise == exerciseID else { return }
        handOnAfterRating(entry)
    }

    /// Undo on the line that replaced the prompt: the answer goes, and the prompt is back (the live demo).
    public func undoAnswer(_ exerciseID: Exercise.ID) {
        write("Could not undo your answer") { try storage.answer(exerciseID: exerciseID, nil) }
    }
}
