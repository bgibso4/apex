extension Migrations {
    /// The exercise catalogue's store (build plan step 2, `docs/decisions/2026-12-22-exercise-catalogue/`). The four
    /// exercise tables are rebuilt, as `v13` rebuilt `program_run`, since a check on a table that exists is a
    /// rebuild: every row is copied, under its own id, and their links kept. Two columns join: how a set is counted
    /// (`reps`, `time-hold` by 5 s, `time-work` by 1 s, `time-unclocked`, `distance`, `round`: `Exercise.CountedBy`)
    /// and what weight it takes (`none`, `whole`, `added`: `Exercise.Weight`). An added exercise always says both,
    /// and its row gets what it behaved as before: reps, None if Bodyweight, else Whole load. An edit of a built-in
    /// says neither until Ben picks one, "as the library says", so it keeps the built-in's own (Dips stays Added to
    /// body, Copenhagen Plank stays timed). The equipment grows to the catalogue's 15 and the muscles to its 21,
    /// written as the store writes a muscle (lowercase, hyphens), and an added exercise takes the 15 s step an edit
    /// already took. It rests on the migrator's deferred foreign key checks, as `v13` does: with them on, dropping
    /// `exercise` would take the muscle rows just copied with it.
    static let exerciseCatalogueV29 = """
        CREATE TABLE exercise_new (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            name TEXT NOT NULL CHECK (trim(name) <> ''),
            equipment TEXT CHECK (equipment IN (\(equipment))),
            counted_by TEXT NOT NULL CHECK (counted_by IN (\(countings))),
            weight TEXT NOT NULL CHECK (weight IN (\(weights))),
            lift_type TEXT NOT NULL CHECK (lift_type IN ('automatic', 'main-lift', 'accessory')),
            progression_step REAL NOT NULL CHECK (progression_step IN (2.5, 5, 10, 15)),
            note TEXT CHECK (note IS NULL OR trim(note) <> ''),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        INSERT INTO exercise_new (id, name, equipment, counted_by, weight, lift_type, progression_step, note,
            created_at, updated_at)
        SELECT id, name, equipment, 'reps', CASE WHEN equipment = 'bodyweight' THEN 'none' ELSE 'whole' END,
            lift_type, progression_step, note, created_at, updated_at
        FROM exercise;
        CREATE TABLE exercise_muscle_new (
            exercise_id TEXT NOT NULL REFERENCES exercise (id) ON DELETE CASCADE,
            muscle TEXT NOT NULL CHECK (muscle IN (\(muscles))),
            PRIMARY KEY (exercise_id, muscle)
        ) STRICT;
        INSERT INTO exercise_muscle_new (exercise_id, muscle) SELECT exercise_id, muscle FROM exercise_muscle;
        CREATE TABLE exercise_edit_new (
            exercise_id TEXT PRIMARY KEY NOT NULL
                CHECK (exercise_id <> '' AND exercise_id NOT GLOB '\(Stored.notSlugShape)'),
            name TEXT NOT NULL CHECK (trim(name) <> ''),
            equipment TEXT CHECK (equipment IN (\(equipment))),
            counted_by TEXT CHECK (counted_by IN (\(countings))),
            weight TEXT CHECK (weight IN (\(weights))),
            lift_type TEXT NOT NULL CHECK (lift_type IN ('automatic', 'main-lift', 'accessory')),
            progression_step REAL NOT NULL CHECK (progression_step IN (2.5, 5, 10, 15)),
            note TEXT CHECK (note IS NULL OR trim(note) <> ''),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        INSERT INTO exercise_edit_new (exercise_id, name, equipment, lift_type, progression_step, note, created_at,
            updated_at)
        SELECT exercise_id, name, equipment, lift_type, progression_step, note, created_at, updated_at
        FROM exercise_edit;
        CREATE TABLE exercise_edit_muscle_new (
            exercise_id TEXT NOT NULL REFERENCES exercise_edit (exercise_id) ON DELETE CASCADE,
            muscle TEXT NOT NULL CHECK (muscle IN (\(muscles))),
            PRIMARY KEY (exercise_id, muscle)
        ) STRICT;
        INSERT INTO exercise_edit_muscle_new (exercise_id, muscle)
        SELECT exercise_id, muscle FROM exercise_edit_muscle;
        DROP TABLE exercise_muscle;
        DROP TABLE exercise;
        DROP TABLE exercise_edit_muscle;
        DROP TABLE exercise_edit;
        ALTER TABLE exercise_new RENAME TO exercise;
        ALTER TABLE exercise_muscle_new RENAME TO exercise_muscle;
        ALTER TABLE exercise_edit_new RENAME TO exercise_edit;
        ALTER TABLE exercise_edit_muscle_new RENAME TO exercise_edit_muscle;
        """

    /// `v29`'s words, written out: a merged migration never changes, so they are never built from the enums.
    private static let equipment = words([
        "barbell", "dumbbell", "cable", "machine", "bodyweight", "kettlebell", "smith-machine", "trap-bar", "ez-bar",
        "landmine", "sled", "medicine-ball", "band", "cardio-machine", "other",
    ])
    private static let muscles = words([
        "quads", "glutes", "hamstrings", "calves", "adductors", "hip-flexors", "shins", "lats", "upper-back",
        "lower-back", "neck", "chest", "front-delts", "rear-delts", "side-delts", "rotator-cuff", "triceps", "biceps",
        "forearms", "core", "obliques",
    ])
    private static let countings = words(["reps", "time-hold", "time-work", "time-unclocked", "distance", "round"])
    private static let weights = words(["none", "whole", "added"])

    /// Words as a check's list: `'reps', 'distance'`.
    private static func words(_ words: [String]) -> String {
        words.map { "'\($0)'" }.joined(separator: ", ")
    }
}
