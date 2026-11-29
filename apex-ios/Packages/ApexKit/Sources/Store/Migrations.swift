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
        return migrator
    }()
}
