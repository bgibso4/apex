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
        var configuration = Configuration()
        configuration.readonly = true
        let source = try DatabaseQueue(path: file.path, configuration: configuration)
        try source.read { database in
            guard try String.fetchOne(database, sql: "PRAGMA quick_check") == "ok" else {
                throw StoreError.notASoundCopy
            }
            guard try !Migrations.migrator.hasBeenSuperseded(database) else { throw StoreError.newerSchema }
        }
        try source.backup(to: queue)
        // An older copy: brought to this build's schema now, as a launch would.
        try Migrations.migrator.migrate(queue)
    }
}
