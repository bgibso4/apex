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
        // One write transaction in SQLite: every page replaced, or none.
        try source.backup(to: queue)
        try source.close()
    }
}
