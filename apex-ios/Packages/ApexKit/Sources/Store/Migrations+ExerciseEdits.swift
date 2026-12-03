extension Migrations {
    /// Edit exercise and Resources (segment 13, plan 2026-12-02-exercise-detail, PR 5). A built-in exercise is
    /// code, so an edit of one is a row of its own keyed by its id (no `REFERENCES`: a built-in has no row),
    /// holding the whole form as saved, its muscles a row each as an added exercise's are; an added one is edited
    /// in its own `exercise` row. A timed exercise's step is seconds (5, 10 or 15), so 15 joins the steps. A link
    /// is a row under a UUID for the exercise, built-in or added, with its address and its title. It does not rest
    /// on `v15`'s tables. A one-time hint that has gone is a row (`hint_seen`), its names written out in the check,
    /// so a new hint is a new migration.
    static let exerciseEditsV16 = """
        CREATE TABLE exercise_edit (
            exercise_id TEXT PRIMARY KEY NOT NULL
                CHECK (exercise_id <> '' AND exercise_id NOT GLOB '\(Stored.notSlugShape)'),
            name TEXT NOT NULL CHECK (trim(name) <> ''),
            equipment TEXT CHECK (equipment IN (
                'barbell', 'dumbbell', 'cable', 'machine', 'bodyweight', 'kettlebell', 'other')),
            lift_type TEXT NOT NULL CHECK (lift_type IN ('automatic', 'main-lift', 'accessory')),
            progression_step REAL NOT NULL CHECK (progression_step IN (2.5, 5, 10, 15)),
            note TEXT CHECK (note IS NULL OR trim(note) <> ''),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE TABLE exercise_edit_muscle (
            exercise_id TEXT NOT NULL REFERENCES exercise_edit (exercise_id) ON DELETE CASCADE,
            muscle TEXT NOT NULL CHECK (muscle IN (
                'quads', 'glutes', 'hamstrings', 'calves', 'adductors', 'hip-flexors', 'lats', 'upper-back', 'lower-back', 'chest', 'front-delts', 'rear-delts', 'side-delts', 'triceps', 'biceps', 'forearms', 'core')),
            PRIMARY KEY (exercise_id, muscle)
        ) STRICT;
        CREATE TABLE exercise_link (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '\(Stored.notSlugShape)'),
            address TEXT NOT NULL CHECK (trim(address) <> ''),
            title TEXT NOT NULL CHECK (trim(title) <> ''),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE INDEX exercise_link_exercise ON exercise_link (exercise_id);
        CREATE TABLE hint_seen (
            hint TEXT PRIMARY KEY NOT NULL CHECK (hint IN ('resources-press-and-hold')),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        """
}
