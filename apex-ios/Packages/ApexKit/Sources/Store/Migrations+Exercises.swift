extension Migrations {
    /// All exercises (segment 14, plan 2026-12-02-all-exercises; v13 is the old records' import). An
    /// exercise Ben adds is a row under a UUID, with what New exercise chose (exercises-decisions r9a): its
    /// muscles a row each, written out here as skip reasons are, so a new muscle is a new migration. The
    /// built-in exercises stay code. An archive is what Ben did, a row and not a flag (turn 13): the
    /// exercise, built-in or added (so no `REFERENCES`: a built-in has no row), and the day; one an
    /// exercise, Unarchive removing it.
    static let exercisesV14 = """
        CREATE TABLE exercise (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            name TEXT NOT NULL CHECK (trim(name) <> ''),
            equipment TEXT CHECK (equipment IN (
                'barbell', 'dumbbell', 'cable', 'machine', 'bodyweight', 'kettlebell', 'other')),
            lift_type TEXT NOT NULL CHECK (lift_type IN ('automatic', 'main-lift', 'accessory')),
            progression_step REAL NOT NULL CHECK (progression_step IN (2.5, 5, 10)),
            note TEXT CHECK (note IS NULL OR trim(note) <> ''),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE TABLE exercise_muscle (
            exercise_id TEXT NOT NULL REFERENCES exercise (id) ON DELETE CASCADE,
            muscle TEXT NOT NULL CHECK (muscle IN (
                'quads', 'glutes', 'hamstrings', 'calves', 'adductors', 'hip-flexors', 'lats', 'upper-back', 'lower-back', 'chest', 'front-delts', 'rear-delts', 'side-delts', 'triceps', 'biceps', 'forearms', 'core')),
            PRIMARY KEY (exercise_id, muscle)
        ) STRICT;
        CREATE TABLE exercise_archive (
            exercise_id TEXT PRIMARY KEY NOT NULL
                CHECK (exercise_id <> '' AND exercise_id NOT GLOB '\(Stored.notSlugShape)'),
            archived_on TEXT NOT NULL CHECK (archived_on GLOB '\(Stored.dayShape)'),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        """
}
