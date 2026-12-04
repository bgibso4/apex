extension Migrations {
    /// A timed set's progression prompt offers a set time (plan 2026-12-03-timed-progression; README `:124`):
    /// `workout_progression` keeps it in `seconds`, a weight still in `pounds`, one or the other. A check on a
    /// table that exists is a rebuild (`programRunEndCheck`): every answer before it, a weight, is copied as it
    /// was, and the table takes the old one's name and its index. Under a day, as a set time is.
    static let workoutProgressionSeconds = """
        CREATE TABLE workout_progression_new (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            workout_id TEXT NOT NULL REFERENCES workout (id),
            exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '\(Stored.notSlugShape)'),
            direction TEXT NOT NULL CHECK (direction IN ('up', 'down')),
            pounds REAL CHECK (pounds > 0 AND pounds < 10000),
            seconds INTEGER CHECK (seconds > 0 AND seconds < 86400),
            taken INTEGER NOT NULL CHECK (taken IN (0, 1)),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at),
            CHECK ((pounds IS NULL) <> (seconds IS NULL))
        ) STRICT;
        INSERT INTO workout_progression_new (id, workout_id, exercise_id, direction, pounds, taken, created_at,
            updated_at)
        SELECT id, workout_id, exercise_id, direction, pounds, taken, created_at, updated_at
        FROM workout_progression;
        DROP TABLE workout_progression;
        ALTER TABLE workout_progression_new RENAME TO workout_progression;
        CREATE UNIQUE INDEX workout_progression_one ON workout_progression (workout_id, exercise_id);
        """
}
