/// What Swap and Add exercise plan (plan 2026-12-02-live-card-actions, section 5).
extension PlannedExercise {
    /// `exercise` standing in for this one (Swap): its sets, their work, its cap and words, and no share of an
    /// est. 1RM, so its weight starts from its own last time.
    func swapped(for exercise: Exercise) -> PlannedExercise {
        PlannedExercise(exercise: exercise, sets: sets, amount: amount, rpeCap: rpeCap, note: note)
    }

    /// `exercise` added to the workout (Add exercise), as `plan` sets it out. No cap: no program states one. Its
    /// numbers come from its last time set by set (`LiveWorkout`).
    static func added(_ exercise: Exercise, plan: WorkoutChange.Plan) -> PlannedExercise {
        PlannedExercise(exercise: exercise, sets: plan.sets, amount: plan.work)
    }
}
