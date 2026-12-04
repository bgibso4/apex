import GRDB

/// The schema, as the changes that made it: one migration per change, named `v1`, `v2`, … and run once each, in
/// order. A migration that has merged is never edited: a database on the phone has already run it. The schema they
/// add up to is `Tests/StoreTests/schema.sql`, which `MigrationTests` compares; `AGENTS.md`, "Data", has the
/// rules every table follows and how to add a migration.
enum Migrations {
    /// Internal: a GRDB type never leaves the gateway. `StoreTests` reaches it with `@testable import Store`.
    static let migrator: DatabaseMigrator = {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("v1") { database in
            // A run of a built-in program: the program's id, and the day the run's first week begins. That day is
            // a day in a plan, so it is a date, not a moment.
            try database.execute(
                sql: """
                    CREATE TABLE program_run (
                        id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
                        program_id TEXT NOT NULL CHECK (program_id <> ''),
                        started_on TEXT NOT NULL CHECK (started_on GLOB '\(Stored.dayShape)'),
                        created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
                        updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
                        CHECK (updated_at >= created_at)
                    ) STRICT
                    """
            )
        }
        migrator.registerMigration("v2") { database in
            // A run can end, and the run the app is on is the one that has not: a clock is not an order, so it
            // is no longer the run made last. The day a run ended is a date, as the day it started is: the app
            // shows the day ("Ended Aug 20"), never a time. The index refuses a second run that has not ended.
            //
            // `v1` could not end a run, so a database it made may hold several. Each but the one `v1` called
            // current (made last, then the greater id) ends on the day the run made after it began. A migration
            // is not a change Ben made, so `updated_at` stays.
            try database.execute(
                sql: """
                    ALTER TABLE program_run
                        ADD COLUMN ended_on TEXT CHECK (ended_on IS NULL OR ended_on GLOB '\(Stored.dayShape)');
                    UPDATE program_run SET ended_on = (
                        SELECT next.started_on FROM program_run AS next
                        WHERE (next.created_at, next.id) > (program_run.created_at, program_run.id)
                        ORDER BY next.created_at, next.id LIMIT 1
                    );
                    CREATE UNIQUE INDEX program_run_current ON program_run ((ended_on IS NULL))
                        WHERE ended_on IS NULL;
                    """
            )
        }
        migrator.registerMigration("v3") { database in
            // A lift's est. 1RM, in pounds: what a program's percentages are taken of. One row per lift, changed
            // in place; the lift's id is its name in lowercase with hyphens, as a program's is, and the table takes
            // only lowercase letters, digits and hyphens: one lift never has two spellings. The weight is
            // above nothing and under 10,000 lb, which no bar holds: arithmetic on it stays in range.
            try database.execute(
                sql: """
                    CREATE TABLE estimated_max (
                        id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
                        lift_id TEXT NOT NULL UNIQUE CHECK (lift_id <> '' AND lift_id NOT GLOB '*[^a-z0-9-]*'),
                        pounds REAL NOT NULL CHECK (pounds > 0 AND pounds < 10000),
                        created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
                        updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
                        CHECK (updated_at >= created_at)
                    ) STRICT
                    """
            )
        }
        migrator.registerMigration("v4") { database in
            // A time Ben paused a run: the day he paused and, once he has, the day he resumed. What he did, never
            // what follows from it: where the run's sessions land afterwards is worked out from the two days
            // (`ProgramRun`). Both are dates, as the days a run started and ended are: the app shows the day
            // ("Since Thu, Aug 20"), never a time. A resume is never before its pause. `program_pause_open`
            // refuses a second pause not yet resumed on one run; a run that ended while paused keeps its pause as
            // it was. `program_pause_run` is the index a column that points at another record has.
            try database.execute(
                sql: """
                    CREATE TABLE program_pause (
                        id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
                        run_id TEXT NOT NULL REFERENCES program_run (id),
                        paused_on TEXT NOT NULL CHECK (paused_on GLOB '\(Stored.dayShape)'),
                        resumed_on TEXT CHECK (resumed_on IS NULL OR resumed_on GLOB '\(Stored.dayShape)'),
                        created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
                        updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
                        CHECK (resumed_on IS NULL OR resumed_on >= paused_on),
                        CHECK (updated_at >= created_at)
                    ) STRICT;
                    CREATE INDEX program_pause_run ON program_pause (run_id);
                    CREATE UNIQUE INDEX program_pause_open ON program_pause (run_id)
                        WHERE resumed_on IS NULL;
                    """
            )
        }
        migrator.registerMigration("v5") { database in
            // A time Ben chose the day his week opens on, for one run: the day of the week, and the day he chose
            // it. What he did, never what follows from it: which weeks then open on that day is worked out from
            // the two (`ProgramRun`). The day he chose it is a date, as a pause's days are: "which week was he in"
            // has one answer. `program_week_start_day` gives a run one choice a day, changed in place when he
            // chooses again that day, and is the index a column that points at another record has.
            // The days of the week are written out here, not taken from code that could change. Their second line
            // starts where the text's own margin is, so the statement holds them on one line.
            try database.execute(
                sql: """
                    CREATE TABLE program_week_start (
                        id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
                        run_id TEXT NOT NULL REFERENCES program_run (id),
                        weekday TEXT NOT NULL CHECK (weekday IN ('monday', 'tuesday', 'wednesday', \
                    'thursday', 'friday', 'saturday', 'sunday')),
                        chosen_on TEXT NOT NULL CHECK (chosen_on GLOB '\(Stored.dayShape)'),
                        created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
                        updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
                        CHECK (updated_at >= created_at)
                    ) STRICT;
                    CREATE UNIQUE INDEX program_week_start_day ON program_week_start (run_id, chosen_on);
                    """
            )
        }
        migrator.registerMigration("v6") { database in
            // A workout: a session of a run's week, started at a moment where Ben was (its zone), and finished
            // once he taps Finish. The day it counts for is its start's date in its own zone (Ben, 2026-12-01).
            // `workout_open` refuses a second unfinished workout; `workout_session` a session done twice (Discard
            // removes the row, so a discarded session can be started again). It is the index on `run_id` too.
            //
            // A set's row holds its numbers whether it is logged or not, so a weight entered before the tick, and
            // the numbers of a set un-logged, are kept; logging it writes the moment and the zone. Its rest is
            // never stored: it runs from the moment the set was logged, for its kind's length, unless skipped.
            //
            // A ticked protocol is a row, with the moment and the zone, as a set is: something Ben did. Every
            // exercise, session and protocol is known as the program knows it: an exercise and a session by their
            // ids, a protocol by its name. An exercise's RPE comes with the screen that stores it.
            try database.execute(
                sql: """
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
            )
        }
        migrator.registerMigration("v7") { database in
            // An exercise of a workout, as Ben rated it: the RPE row under its last set (6 to 10, five stops;
            // none until he slides it). One row an exercise a workout, changed in place when he rates again.
            // Its index on (workout_id, exercise_id) is the index on `workout_id` too.
            try database.execute(
                sql: """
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
            )
        }
        migrator.registerMigration("v8") { database in
            // The timed set running in a workout: which set, and the moment ▶ started it, with the zone he was in
            // (something Ben did). Stored, so a kill finds it still running, or run out at its moment (decision
            // 4B: "The time should be up to date and everything"). One a workout at most (`workout_timer_one`,
            // the index on `workout_id` too); logging its set, Finish, Discard and Delete remove it.
            try database.execute(
                sql: """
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
            )
        }
        migrator.registerMigration("v9") { database in
            // What Ben answered to an exercise's progression prompt in a workout (plan 2026-12-01-workout-finishing,
            // 6c): up or down, the weight offered, and whether he took it (✓) or not (✕, or the card left with the
            // prompt showing). His answer, never what follows from it: next session's weight is read from it. One
            // an exercise a workout (`workout_progression_one`, the index on `workout_id` too); a change to the
            // exercise's sets or rating removes it, and Discard and Delete remove it with the workout.
            try database.execute(
                sql: """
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
            )
        }
        migrator.registerMigration("v10") { database in
            // Why Ben skipped an exercise of a workout (issue 152, item 6: the skip sheet): one of the standard
            // menu's reasons, as he picks it, before he finishes. What he gave, never what follows from it: that an
            // exercise was skipped is that nothing of it was logged, and a reason is optional. One an exercise a
            // workout (`workout_skip_reason_one`, the index on `workout_id` too); logging a set of the exercise
            // removes it, and Discard and Delete remove it with the workout. The reasons are written out here, not
            // read from `SkipReason`: a merged migration never changes, and a new reason is a new migration.
            try database.execute(
                sql: """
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
            )
        }
        migrator.registerMigration("v11") { database in
            // What Ben wrote about a finished workout (segment 9c, the Session Detail Demo's notes): the workout's
            // own note (`exercise_id` NULL) and a note on any of its exercises, changed in place, never empty (no
            // text is no row). One a workout and exercise: `UNIQUE (workout_id, exercise_id)` would let two NULLs
            // in, so the index is on the exercise with the workout's own as '', which no exercise id can be. It
            // starts with `workout_id`, so it is that column's index too. Discard and Delete remove the rows.
            try database.execute(
                sql: """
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
            )
        }
        migrator.registerMigration("v12") { database in
            // The pain Ben gave a finished workout at Home's next-day check-in (segment 7, home-decisions turns 21
            // and 22): 0 (none) to 10 (worst), and the moment he rated it with the zone he was in. What he answered,
            // never what follows from it: whether the check-in is due is worked out from the workout's end. One
            // answer a workout (`workout_pain_one`, the index on `workout_id` too), changed in place; Discard and
            // Delete remove it with the workout.
            try database.execute(
                sql: """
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
            )
        }
        migrator.registerMigration("v13") { database in
            // A run's last day is never before its first (segment 11): `programRunEndCheck`.
            try database.execute(sql: programRunEndCheck)
        }
        migrator.registerMigration("v14") { database in try database.execute(sql: exercisesV14) }
        migrator.registerMigration("v15") { database in try database.execute(sql: workoutOrderV15) }
        migrator.registerMigration("v16") { database in try database.execute(sql: exerciseEditsV16) }
        migrator.registerMigration("v17") { database in try database.execute(sql: workoutChangeV17) }
        migrator.registerMigration("v18") { database in try database.execute(sql: settingsV18) }
        migrator.registerMigration("v19") { database in try database.execute(sql: loggedRunsV19) }
        // v20 needs only v17; a database migrated by a build without v19 takes v19 after v20 (separate tables).
        migrator.registerMigration("v20") { database in try database.execute(sql: workoutChangePlanV20) }
        // setting without its list of names and values (Notifications, 2026-12-03).
        migrator.registerMigration("v21") { database in try database.execute(sql: settingsNamesV21) }
        migrator.registerMigration("v22") { database in try database.execute(sql: kilogramsV22) }
        migrator.registerMigration("v23") { database in try database.execute(sql: workoutExerciseSets) }
        migrator.registerMigration("v24") { database in try database.execute(sql: workoutProgressionSeconds) }
        migrator.registerMigration("v25") { database in try database.execute(sql: workoutWithoutProgramV25) }
        return migrator
    }()
}

extension Migrations {
    /// A run's last day is never before its first (segment 11). The store's own write held it alone
    /// (`ended_on = MAX(?, started_on)`) until bringing the old records over became the second writer of
    /// `ended_on`, which AGENTS.md ("Data") says adds the check. A check on a table that exists is a rebuild:
    /// the rows are copied into the new table, a run that somehow ended before it began ending on its first
    /// day (`MAX` keeps a NULL), and the table takes the old one's name and its index.
    static let programRunEndCheck = """
        CREATE TABLE program_run_new (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            program_id TEXT NOT NULL CHECK (program_id <> ''),
            started_on TEXT NOT NULL CHECK (started_on GLOB '\(Stored.dayShape)'),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            ended_on TEXT CHECK (ended_on IS NULL OR ended_on GLOB '\(Stored.dayShape)'),
            CHECK (updated_at >= created_at),
            CHECK (ended_on IS NULL OR ended_on >= started_on)
        ) STRICT;
        INSERT INTO program_run_new (id, program_id, started_on, created_at, updated_at, ended_on)
        SELECT id, program_id, started_on, created_at, updated_at, MAX(ended_on, started_on)
        FROM program_run;
        DROP TABLE program_run;
        ALTER TABLE program_run_new RENAME TO program_run;
        CREATE UNIQUE INDEX program_run_current ON program_run ((ended_on IS NULL))
            WHERE ended_on IS NULL;
        """
}
