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

    /// What Add exercise planned, kept with the add (plan 2026-12-03-live-followups, section 1): its sets, their kind
    /// and the first set's amount, so Workout complete, History, Session detail and Home's resume card plan it as
    /// the live screen did, however long after. A swap keeps none (all three NULL), and so does an add kept before
    /// this migration, which is worked out from last time. All three or none, and only on an add: a check on a
    /// table that exists is a rebuild, the rows copied as they are, the indexes made again.
    static let workoutChangePlanV20 = """
        CREATE TABLE workout_change_new (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            workout_id TEXT NOT NULL REFERENCES workout (id),
            exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '\(Stored.notSlugShape)'),
            replaces TEXT CHECK (
                replaces IS NULL OR (replaces <> '' AND replaces NOT GLOB '\(Stored.notSlugShape)'
                    AND replaces <> exercise_id)),
            planned_sets INTEGER CHECK (planned_sets IS NULL OR planned_sets >= 1),
            planned_kind TEXT CHECK (planned_kind IS NULL OR planned_kind IN ('reps', 'seconds', 'meters')),
            planned_amount INTEGER CHECK (planned_amount IS NULL OR planned_amount >= 0),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at),
            CHECK ((planned_sets IS NULL) = (planned_kind IS NULL)
                AND (planned_kind IS NULL) = (planned_amount IS NULL)),
            CHECK (planned_sets IS NULL OR replaces IS NULL)
        ) STRICT;
        INSERT INTO workout_change_new (id, workout_id, exercise_id, replaces, created_at, updated_at)
        SELECT id, workout_id, exercise_id, replaces, created_at, updated_at FROM workout_change;
        DROP TABLE workout_change;
        ALTER TABLE workout_change_new RENAME TO workout_change;
        CREATE UNIQUE INDEX workout_change_one ON workout_change (workout_id, exercise_id);
        CREATE UNIQUE INDEX workout_change_replaces ON workout_change (workout_id, replaces);
        """
}
