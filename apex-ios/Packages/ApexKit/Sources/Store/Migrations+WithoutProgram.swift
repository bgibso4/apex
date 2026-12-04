extension Migrations {
    /// A workout without a program (plan 2026-12-04-workout-without-a-program, section 1): it is of no run, no week
    /// and no session, so the three are nullable, and together: a workout is of one session of one week of one run,
    /// or of none. `workout_session` stays as it was: a unique index counts NULLs as distinct, so any number of
    /// workouts without a program fit, and a run's session is still done once. A check on a table that exists is a
    /// rebuild: the rows copied as they are (every one keeps its run, week and session), the indexes made again.
    /// The tables that reference `workout (id)` keep their rows: the migration runs with foreign keys checked at
    /// its end (GRDB's `.deferred`), as `v20` did.
    static let workoutWithoutProgramV24 = """
        CREATE TABLE workout_new (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            run_id TEXT REFERENCES program_run (id),
            week INTEGER CHECK (week IS NULL OR week >= 1),
            session_id TEXT CHECK (session_id IS NULL OR (session_id <> '' AND session_id NOT GLOB '\(Stored.notSlugShape)')),
            started_at TEXT NOT NULL CHECK (started_at GLOB '\(Stored.instantShape)'),
            started_zone TEXT NOT NULL CHECK (started_zone <> ''),
            finished_at TEXT CHECK (finished_at IS NULL OR finished_at GLOB '\(Stored.instantShape)'),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (finished_at IS NULL OR finished_at >= started_at),
            CHECK (updated_at >= created_at),
            CHECK ((run_id IS NULL) = (week IS NULL) AND (week IS NULL) = (session_id IS NULL))
        ) STRICT;
        INSERT INTO workout_new (id, run_id, week, session_id, started_at, started_zone, finished_at, created_at,
            updated_at)
        SELECT id, run_id, week, session_id, started_at, started_zone, finished_at, created_at, updated_at
        FROM workout;
        DROP TABLE workout;
        ALTER TABLE workout_new RENAME TO workout;
        CREATE UNIQUE INDEX workout_open ON workout ((finished_at IS NULL)) WHERE finished_at IS NULL;
        CREATE UNIQUE INDEX workout_session ON workout (run_id, week, session_id);
        """
}
