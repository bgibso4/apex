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
        return migrator
    }()
}
