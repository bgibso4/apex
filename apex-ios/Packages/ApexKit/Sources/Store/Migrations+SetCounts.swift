extension Migrations {
    /// Edit sets' count (plan 2026-12-03-edit-sets): how many sets an exercise of a workout has once Ben changed
    /// them, beside its RPE in the row the workout already keeps for it. None, the plan's count, so every workout
    /// stored before reads as it did. Registered as the migration after `v21` (`Migrations.migrator`): its number is
    /// that one line.
    static let workoutExerciseSets = """
        ALTER TABLE workout_exercise ADD COLUMN sets INTEGER CHECK (sets IS NULL OR sets >= 1);
        """
}
