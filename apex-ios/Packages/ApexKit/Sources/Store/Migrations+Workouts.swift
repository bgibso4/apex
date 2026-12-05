/// Migrations `v6` to `v12`: a workout and what Ben logs in it. Moved here word for word from `Migrations.swift`
/// (2026-12-04), so the migrator stays a list of registrations.
extension Migrations {
    /// A workout: a session of a run's week, started at a moment where Ben was (its zone), and finished
    /// once he taps Finish. The day it counts for is its start's date in its own zone (Ben, 2026-12-01).
    /// `workout_open` refuses a second unfinished workout; `workout_session` a session done twice (Discard
    /// removes the row, so a discarded session can be started again). It is the index on `run_id` too.
    ///
    /// A set's row holds its numbers whether it is logged or not, so a weight entered before the tick, and
    /// the numbers of a set un-logged, are kept; logging it writes the moment and the zone. Its rest is
    /// never stored: it runs from the moment the set was logged, for its kind's length, unless skipped.
    ///
    /// A ticked protocol is a row, with the moment and the zone, as a set is: something Ben did. Every
    /// exercise, session and protocol is known as the program knows it: an exercise and a session by their
    /// ids, a protocol by its name. An exercise's RPE comes with the screen that stores it.
    static let workoutV6 = """
        CREATE TABLE workout (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            run_id TEXT NOT NULL REFERENCES program_run (id),
            week INTEGER NOT NULL CHECK (week >= 1),
            session_id TEXT NOT NULL CHECK (session_id <> '' AND session_id NOT GLOB '*[^a-z0-9-]*'),
            started_at TEXT NOT NULL CHECK (started_at GLOB '\(Stored.instantShape)'),
            started_zone TEXT NOT NULL CHECK (started_zone <> ''),
            finished_at TEXT CHECK (finished_at IS NULL OR finished_at GLOB '\(Stored.instantShape)'),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (finished_at IS NULL OR finished_at >= started_at),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE UNIQUE INDEX workout_open ON workout ((finished_at IS NULL)) WHERE finished_at IS NULL;
        CREATE UNIQUE INDEX workout_session ON workout (run_id, week, session_id);
        CREATE TABLE workout_set (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            workout_id TEXT NOT NULL REFERENCES workout (id),
            exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '*[^a-z0-9-]*'),
            set_number INTEGER NOT NULL CHECK (set_number >= 1),
            pounds REAL CHECK (pounds IS NULL OR (pounds >= 0 AND pounds < 10000)),
            reps INTEGER CHECK (reps IS NULL OR reps >= 0),
            seconds INTEGER CHECK (seconds IS NULL OR seconds >= 0),
            meters INTEGER CHECK (meters IS NULL OR meters >= 0),
            logged_at TEXT CHECK (logged_at IS NULL OR logged_at GLOB '\(Stored.instantShape)'),
            logged_zone TEXT CHECK (logged_zone IS NULL OR logged_zone <> ''),
            rest_skipped INTEGER NOT NULL DEFAULT 0 CHECK (rest_skipped IN (0, 1)),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK ((logged_at IS NULL) = (logged_zone IS NULL)),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE UNIQUE INDEX workout_set_place ON workout_set (workout_id, exercise_id, set_number);
        CREATE TABLE workout_protocol (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            workout_id TEXT NOT NULL REFERENCES workout (id),
            part TEXT NOT NULL CHECK (part IN ('warm-up', 'post-workout')),
            name TEXT NOT NULL CHECK (name <> ''),
            ticked_at TEXT NOT NULL CHECK (ticked_at GLOB '\(Stored.instantShape)'),
            ticked_zone TEXT NOT NULL CHECK (ticked_zone <> ''),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE UNIQUE INDEX workout_protocol_one ON workout_protocol (workout_id, part, name);
        """

    /// An exercise of a workout, as Ben rated it: the RPE row under its last set (6 to 10, five stops;
    /// none until he slides it). One row an exercise a workout, changed in place when he rates again.
    /// Its index on (workout_id, exercise_id) is the index on `workout_id` too.
    static let workoutExerciseV7 = """
        CREATE TABLE workout_exercise (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            workout_id TEXT NOT NULL REFERENCES workout (id),
            exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '\(Stored.notSlugShape)'),
            rpe INTEGER CHECK (rpe IS NULL OR rpe BETWEEN 6 AND 10),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE UNIQUE INDEX workout_exercise_one ON workout_exercise (workout_id, exercise_id);
        """

    /// The timed set running in a workout: which set, and the moment ▶ started it, with the zone he was in
    /// (something Ben did). Stored, so a kill finds it still running, or run out at its moment (decision
    /// 4B: "The time should be up to date and everything"). One a workout at most (`workout_timer_one`,
    /// the index on `workout_id` too); logging its set, Finish, Discard and Delete remove it.
    static let workoutTimerV8 = """
        CREATE TABLE workout_timer (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            workout_id TEXT NOT NULL REFERENCES workout (id),
            exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '\(Stored.notSlugShape)'),
            set_number INTEGER NOT NULL CHECK (set_number >= 1),
            started_at TEXT NOT NULL CHECK (started_at GLOB '\(Stored.instantShape)'),
            started_zone TEXT NOT NULL CHECK (started_zone <> ''),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE UNIQUE INDEX workout_timer_one ON workout_timer (workout_id);
        """

    /// What Ben answered to an exercise's progression prompt in a workout (plan 2026-12-01-workout-finishing,
    /// 6c): up or down, the weight offered, and whether he took it (✓) or not (✕, or the card left with the
    /// prompt showing). His answer, never what follows from it: next session's weight is read from it. One
    /// an exercise a workout (`workout_progression_one`, the index on `workout_id` too); a change to the
    /// exercise's sets or rating removes it, and Discard and Delete remove it with the workout.
    static let workoutProgressionV9 = """
        CREATE TABLE workout_progression (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            workout_id TEXT NOT NULL REFERENCES workout (id),
            exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '\(Stored.notSlugShape)'),
            direction TEXT NOT NULL CHECK (direction IN ('up', 'down')),
            pounds REAL NOT NULL CHECK (pounds > 0 AND pounds < 10000),
            taken INTEGER NOT NULL CHECK (taken IN (0, 1)),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE UNIQUE INDEX workout_progression_one ON workout_progression (workout_id, exercise_id);
        """

    /// Why Ben skipped an exercise of a workout (issue 152, item 6: the skip sheet): one of the standard
    /// menu's reasons, as he picks it, before he finishes. What he gave, never what follows from it: that an
    /// exercise was skipped is that nothing of it was logged, and a reason is optional. One an exercise a
    /// workout (`workout_skip_reason_one`, the index on `workout_id` too); logging a set of the exercise
    /// removes it, and Discard and Delete remove it with the workout. The reasons are written out here, not
    /// read from `SkipReason`: a merged migration never changes, and a new reason is a new migration.
    static let workoutSkipReasonV10 = """
        CREATE TABLE workout_skip_reason (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            workout_id TEXT NOT NULL REFERENCES workout (id),
            exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '\(Stored.notSlugShape)'),
            reason TEXT NOT NULL CHECK (reason IN ('ran-out-of-time', 'no-equipment', 'machine-busy', 'it-hurt')),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE UNIQUE INDEX workout_skip_reason_one ON workout_skip_reason (workout_id, exercise_id);
        """

    /// What Ben wrote about a finished workout (segment 9c, the Session Detail Demo's notes): the workout's
    /// own note (`exercise_id` NULL) and a note on any of its exercises, changed in place, never empty (no
    /// text is no row). One a workout and exercise: `UNIQUE (workout_id, exercise_id)` would let two NULLs
    /// in, so the index is on the exercise with the workout's own as '', which no exercise id can be. It
    /// starts with `workout_id`, so it is that column's index too. Discard and Delete remove the rows.
    static let workoutNoteV11 = """
        CREATE TABLE workout_note (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            workout_id TEXT NOT NULL REFERENCES workout (id),
            exercise_id TEXT CHECK (exercise_id <> '' AND exercise_id NOT GLOB '\(Stored.notSlugShape)'),
            text TEXT NOT NULL CHECK (trim(text) <> ''),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE UNIQUE INDEX workout_note_one ON workout_note (workout_id, COALESCE(exercise_id, ''));
        """

    /// The pain Ben gave a finished workout at Home's next-day check-in (segment 7, home-decisions turns 21
    /// and 22): 0 (none) to 10 (worst), and the moment he rated it with the zone he was in. What he answered,
    /// never what follows from it: whether the check-in is due is worked out from the workout's end. One
    /// answer a workout (`workout_pain_one`, the index on `workout_id` too), changed in place; Discard and
    /// Delete remove it with the workout.
    static let workoutPainV12 = """
        CREATE TABLE workout_pain (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            workout_id TEXT NOT NULL REFERENCES workout (id),
            pain INTEGER NOT NULL CHECK (pain BETWEEN 0 AND 10),
            rated_at TEXT NOT NULL CHECK (rated_at GLOB '\(Stored.instantShape)'),
            rated_zone TEXT NOT NULL CHECK (rated_zone <> ''),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE UNIQUE INDEX workout_pain_one ON workout_pain (workout_id);
        """
}
