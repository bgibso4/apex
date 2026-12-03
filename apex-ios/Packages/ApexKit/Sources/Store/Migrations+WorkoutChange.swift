extension Migrations {
    /// The exercises a workout holds that its session does not plan as it is (the live card's Swap, ••• › Add
    /// exercise): the exercise done and the planned one it stands in for (`replaces`), or none for one added. What
    /// Ben did, so a kill keeps it and Workout complete, Session detail and History read it. An exercise is in a
    /// workout once (`workout_change_one`, the index on `workout_id` too), and a planned one is stood in for once
    /// (`workout_change_replaces`); Undo swap and the bin remove the row, Discard and Delete with the workout.
    static let workoutChangeV17 = """
        CREATE TABLE workout_change (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            workout_id TEXT NOT NULL REFERENCES workout (id),
            exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '\(Stored.notSlugShape)'),
            replaces TEXT CHECK (
                replaces IS NULL OR (replaces <> '' AND replaces NOT GLOB '\(Stored.notSlugShape)'
                    AND replaces <> exercise_id)),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE UNIQUE INDEX workout_change_one ON workout_change (workout_id, exercise_id);
        CREATE UNIQUE INDEX workout_change_replaces ON workout_change (workout_id, replaces);
        """
}
