/// Swap and Add exercise laid into a workout (plan 2026-12-02-live-card-actions, section 5).
extension LiveWorkout {
    /// A session's planned slots with the workout's changes: a swapped-in exercise in the place of the one it
    /// stands in for, each added one a slot of its own after them (`WorkoutOrder.arranged` then places it).
    struct Changed {
        let slots: [ExerciseSlot<PlannedExercise>]
        /// The planned exercise each swapped-in one stands in for.
        let replaced: [Exercise.ID: Exercise]
        /// Why each swapped-in one was swapped in, where Ben said.
        let reasons: [Exercise.ID: SwapReason]
        let added: Set<Exercise.ID>
    }

    /// `planned` with `changes` applied: an exercise found as planned, in a program, among the catalogue's `known`
    /// (the library as Ben edited it), or as the store keeps one Ben added. A change of an exercise this build does
    /// not know is left out.
    static func changed(
        _ planned: [ExerciseSlot<PlannedExercise>],
        by changes: [WorkoutChange],
        among programs: [Program],
        known catalogued: [Exercise],
        last: [Exercise.ID: LastTime]
    ) -> Changed {
        let plannedExercises = planned.flatMap(\.members).map(\.exercise)
        let builtIn =
            plannedExercises + programs.flatMap { $0.sessions.flatMap(\.exercises).map(\.exercise) } + catalogued
        func known(_ id: Exercise.ID) -> Exercise? { builtIn.first { $0.id == id } }
        let resolved = changes.compactMap { change in (change.stored ?? known(change.exerciseID)).map { (change, $0) } }
        var swaps: [Exercise.ID: Exercise] = [:]
        var replaced: [Exercise.ID: Exercise] = [:]
        var reasons: [Exercise.ID: SwapReason] = [:]
        var added: [ExerciseSlot<PlannedExercise>] = []
        for (change, exercise) in resolved {
            if let plannedID = change.replaces {
                guard let standsFor = plannedExercises.first(where: { $0.id == plannedID }) else { continue }
                swaps[plannedID] = exercise
                replaced[exercise.id] = standsFor
                reasons[exercise.id] = change.reason
            } else {
                // An add kept before `v20` has no plan: worked out from last time, as it was then.
                let plan = change.plan ?? WorkoutChange.Plan(last: last[exercise.id], countedBy: exercise.countedBy)
                added.append(.single(PlannedExercise.added(exercise, plan: plan)))
            }
        }
        let slots = planned.compactMap { slot in
            slot.compactMap { planned in swaps[planned.exercise.id].map { planned.swapped(for: $0) } ?? planned }
        }
        return Changed(
            slots: slots + added,
            replaced: replaced,
            reasons: reasons,
            added: Set(added.flatMap(\.members).map(\.exercise.id))
        )
    }
}
