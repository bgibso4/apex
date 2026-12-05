extension Migrations {
    /// A run of a built-in program: the program's id, and the day the run's first week begins. That day is a day in
    /// a plan, so it is a date, not a moment. Moved here word for word from `Migrations.migrator`, whose body had
    /// reached its length limit.
    static let programRunV1 = """
        CREATE TABLE program_run (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            program_id TEXT NOT NULL CHECK (program_id <> ''),
            started_on TEXT NOT NULL CHECK (started_on GLOB '\(Stored.dayShape)'),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT
        """
}
