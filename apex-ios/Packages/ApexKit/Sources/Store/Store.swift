import Core
import Foundation
import GRDB

/// The app's database: SQLite, on the phone, the source of truth. The only module that knows SQL or GRDB.
/// Reads and writes are synchronous: each is a query of a row or two on one connection. Each table's statements
/// are in an extension of their own (`Store+ProgramRuns.swift`).
public struct Store: Sendable {
    public enum Location: Sendable {
        /// A database that lives as long as the store: for tests, previews and designed states.
        case inMemory
        case file(URL)
    }

    let queue: DatabaseQueue
    /// The instant it is now, for a row's `created_at` and `updated_at`.
    let now: @Sendable () -> Date

    /// Opens the database, making its folder if needed, and brings it to the newest schema.
    /// Throws `StoreError.newerSchema` for a database a newer build has migrated, and changes nothing in it.
    public init(_ location: Location, now: @escaping @Sendable () -> Date = { .now }) throws {
        self.now = now
        switch location {
        case .inMemory:
            queue = try DatabaseQueue()
        case .file(let url):
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            queue = try DatabaseQueue(path: url.path)
        }
        guard try !queue.read(Migrations.migrator.hasBeenSuperseded) else { throw StoreError.newerSchema }
        try Migrations.migrator.migrate(queue)
    }
}
