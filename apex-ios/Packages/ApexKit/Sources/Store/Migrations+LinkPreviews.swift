extension Migrations {
    /// A link's preview (plan `link-previews`, Ben's pick A, 2026-12-04): the file of its picture, kept beside the
    /// database and named for the link so a file is never two links', and when its preview was fetched, found or
    /// not. Both stay NULL for a link never fetched, which is every link before this migration (no backfill). A
    /// rebuild rather than two added columns, so the table reads as one statement: the rows copied as they are, the
    /// index made again. No table references `exercise_link`.
    static let exerciseLinkPreviewV26 = """
        CREATE TABLE exercise_link_new (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '\(Stored.notSlugShape)'),
            address TEXT NOT NULL CHECK (trim(address) <> ''),
            title TEXT NOT NULL CHECK (trim(title) <> ''),
            image_file TEXT CHECK (image_file IS NULL OR image_file = id || '.jpg'),
            fetched_at TEXT CHECK (fetched_at IS NULL OR fetched_at GLOB '\(Stored.instantShape)'),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        INSERT INTO exercise_link_new (id, exercise_id, address, title, created_at, updated_at)
        SELECT id, exercise_id, address, title, created_at, updated_at FROM exercise_link;
        DROP TABLE exercise_link;
        ALTER TABLE exercise_link_new RENAME TO exercise_link;
        CREATE INDEX exercise_link_exercise ON exercise_link (exercise_id);
        """
}
