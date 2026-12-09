import Core
import Foundation
import GRDB
import Training

/// The database's half of the backup (issue 224, Ben's pick A, 2026-12-07): both directions go through SQLite's
/// own backup, page by page inside SQLite, so a copy is the database at one moment and never a half-written file
/// read while it changes, and a restore replaces every page at once.
extension Store: DatabaseCopies {
    public func copy(to file: URL) throws {
        let copy = try DatabaseQueue(path: file.path)
        try queue.backup(to: copy)
        try copy.close()
    }

    public func restore(from file: URL) throws {
        let source = try Self.openCopy(at: file)
        defer {
            // try? because the restore is done or refused: a close that fails leaves only a work file open.
            try? source.close()
        }
        // One write transaction in SQLite: every page replaced, or none.
        try source.backup(to: queue)
    }

    public func contents() throws -> BackupContents {
        try queue.read(Self.contents)
    }

    public func contents(ofCopyAt file: URL) throws -> BackupContents {
        let copy = try Self.openCopy(at: file)
        defer {
            // try? because the figures are read: a close that fails leaves only a work file open.
            try? copy.close()
        }
        return try copy.read(Self.contents)
    }

    /// The copy at `file`, checked and brought to this build's schema in its own file: a copy a newer build made,
    /// one that is not a sound database, or one whose migration fails is refused.
    private static func openCopy(at file: URL) throws -> DatabaseQueue {
        let source = try DatabaseQueue(path: file.path)
        try source.read { database in
            guard try String.fetchOne(database, sql: "PRAGMA quick_check") == "ok" else {
                throw StoreError.notASoundCopy
            }
            guard try !Migrations.migrator.hasBeenSuperseded(database) else { throw StoreError.newerSchema }
        }
        // An older copy is brought to this build's schema in its own file first: a migration that fails then
        // leaves the database as it was.
        try Migrations.migrator.migrate(source)
        return source
    }

    private static func contents(_ database: Database) throws -> BackupContents {
        let count = { (sql: String) in try Int.fetchOne(database, sql: sql) ?? 0 }
        let latest = try Row.fetchOne(
            database,
            sql: """
                SELECT started_at, started_zone FROM workout WHERE finished_at IS NOT NULL
                ORDER BY started_at DESC, id DESC LIMIT 1
                """)
        return BackupContents(
            workouts: try count("SELECT COUNT(*) FROM workout WHERE finished_at IS NOT NULL"),
            runs: try count("SELECT COUNT(*) FROM logged_run"),
            programs: try count("SELECT COUNT(*) FROM program_run"),
            latestWorkout: try latest.map { row in
                let zoneName: String = row["started_zone"]
                guard let zone = TimeZone(identifier: zoneName) else { throw StoreError.notATimeZone(zoneName) }
                return Day(try Stored.date(row["started_at"]), in: zone)
            })
    }
}
