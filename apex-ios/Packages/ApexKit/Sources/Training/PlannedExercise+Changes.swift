/// What Swap and Add exercise plan (plan 2026-12-02-live-card-actions, section 5).
extension PlannedExercise {
    /// An exercise never done, added: so many sets to fill in (the live demo's "Never done, you fill in the first
    /// set", `0/3`).
    static let setsWhenNeverDone = 3

    /// `exercise` standing in for this one (Swap): its sets, their work, its cap and words, and no share of an
    /// est. 1RM, so its weight starts from its own last time.
    func swapped(for exercise: Exercise) -> PlannedExercise {
        PlannedExercise(exercise: exercise, sets: sets, amount: amount, rpeCap: rpeCap, note: note)
    }

    /// `exercise` added to the workout (Add exercise): its last time's sets and their work, or three sets of reps
    /// to fill in when never done. No cap: no program states one. Its numbers come from its last time set by set
    /// (`LiveWorkout`), never from the work here, which says only what kind of set it is.
    static func added(_ exercise: Exercise, last: LastTime?) -> PlannedExercise {
        let first = last?.inOrder.first
        let amount: SetWork.Amount =
            if let seconds = first?.seconds {
                .seconds(seconds)
            } else if let meters = first?.meters, first?.reps == nil {
                .meters(meters)
            } else {
                .reps(first?.reps ?? 0)
            }
        return PlannedExercise(exercise: exercise, sets: last?.sets.count ?? setsWhenNeverDone, amount: amount)
    }
}
