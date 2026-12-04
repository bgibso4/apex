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

    /// This exercise with `count` sets in place of its plan's: Edit sets' count (`WorkoutRecord.setCounts`), with
    /// everything else as planned (plan 2026-12-03-edit-sets).
    func withSets(_ count: Int?) -> PlannedExercise {
        guard let count, count != sets else { return self }
        return PlannedExercise(
            exercise: exercise,
            sets: count,
            amount: amount,
            percent: percent,
            rpeCap: rpeCap,
            note: note,
            perSide: perSide,
            isHeavySingle: isHeavySingle
        )
    }
}
