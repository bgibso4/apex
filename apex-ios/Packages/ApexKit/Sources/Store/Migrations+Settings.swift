extension Migrations {
    /// The settings Ben chose (settings-decisions 2b, Locked: Weight lb | kg and Distance mi | km). A setting is his
    /// data, so it is a row and travels with a backup and the old records' import, never the system's defaults. One
    /// row a setting (`setting_one`), changed in place; no row is the standard unit, what the mocks show. Its values
    /// are written out in the `CHECK`: a new setting, or a new value, is a new migration. `v18` makes its own table
    /// and needs neither `v16` nor `v17`.
    static let settingsV18 = """
        CREATE TABLE setting (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            name TEXT NOT NULL,
            value TEXT NOT NULL,
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK ((name = 'weight' AND value IN ('lb', 'kg')) OR (name = 'distance' AND value IN ('mi', 'km'))),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE UNIQUE INDEX setting_one ON setting (name);
        """
}
