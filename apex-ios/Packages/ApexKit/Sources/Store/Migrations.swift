import GRDB

/// The schema, as the changes that made it: one migration per change, named `v1`, `v2`, … and run once each, in
/// order. A migration that has merged is never edited: a database on the phone has already run it. The schema they
/// add up to is `Tests/StoreTests/schema.sql`, which `MigrationTests` compares; `AGENTS.md`, "Data", has the
/// rules every table follows and how to add a migration.
enum Migrations {
    /// Internal: a GRDB type never leaves the gateway. `StoreTests` reaches it with `@testable import Store`.
    static let migrator: DatabaseMigrator = {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("v1") { database in try database.execute(sql: programRunV1) }
        migrator.registerMigration("v2") { database in try database.execute(sql: programRunEndV2) }
        migrator.registerMigration("v3") { database in try database.execute(sql: estimatedMaxV3) }
        migrator.registerMigration("v4") { database in try database.execute(sql: programPauseV4) }
        migrator.registerMigration("v5") { database in try database.execute(sql: programWeekStartV5) }
        migrator.registerMigration("v6") { database in try database.execute(sql: workoutV6) }
        migrator.registerMigration("v7") { database in try database.execute(sql: workoutExerciseV7) }
        migrator.registerMigration("v8") { database in try database.execute(sql: workoutTimerV8) }
        migrator.registerMigration("v9") { database in try database.execute(sql: workoutProgressionV9) }
        migrator.registerMigration("v10") { database in try database.execute(sql: workoutSkipReasonV10) }
        migrator.registerMigration("v11") { database in try database.execute(sql: workoutNoteV11) }
        migrator.registerMigration("v12") { database in try database.execute(sql: workoutPainV12) }
        // A run's last day is never before its first (segment 11): `programRunEndCheck`.
        migrator.registerMigration("v13") { database in try database.execute(sql: programRunEndCheck) }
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
        migrator.registerMigration("v26") { database in try database.execute(sql: workoutChangeReasonV26) }
        migrator.registerMigration("v27") { database in try database.execute(sql: exerciseLinkPreviewV27) }
        migrator.registerMigration("v28") { database in try database.execute(sql: healthDayV28) }
        // The four exercise tables rebuilt for the catalogue (build plan step 2): `exerciseCatalogueV29`.
        migrator.registerMigration("v29") { database in try database.execute(sql: exerciseCatalogueV29) }
        // The old records' six added exercises onto the built-ins Ben ruled (catalogue step 5): `oldExerciseMergeV30`.
        migrator.registerMigration("v30") { database in try database.execute(sql: oldExerciseMergeV30) }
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
