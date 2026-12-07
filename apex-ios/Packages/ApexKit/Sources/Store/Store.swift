import Foundation
import GRDB
import Training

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
    /// Rung after every write (`write(_:)`), so whoever shows data reads it again.
    let bell: StorageBell
    /// The folder of the links' preview pictures (`Store+LinkPreviews.swift`): beside a database on disk, its own;
    /// a temporary one for a database in memory.
    let previews: URL

    /// Opens the database, making its folder if needed, and brings it to the newest schema.
    /// Throws `StoreError.newerSchema` for a database a newer build has migrated, and changes nothing in it.
    public init(
        _ location: Location, now: @escaping @Sendable () -> Date = { .now }, bell: StorageBell = StorageBell()
    ) throws {
        self.now = now
        self.bell = bell
        switch location {
        case .inMemory:
            queue = try DatabaseQueue()
            previews = FileManager.default.temporaryDirectory.appending(path: "apex-link-previews-\(UUID().uuidString)")
        case .file(let url):
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            queue = try DatabaseQueue(path: url.path)
            previews = Self.previewsFolder(of: url)
        }
        guard try !queue.read(Migrations.migrator.hasBeenSuperseded) else { throw StoreError.newerSchema }
        try Migrations.migrator.migrate(queue)
        sweepPreviewsOrLog()
    }

    /// The one way a statement that changes rows is run: in a transaction, and then the bell rings, so no write
    /// can forget to tell the screens. A write that throws rings nothing.
    func write<Result>(_ updates: (Database) throws -> Result) throws -> Result {
        let result = try queue.write(updates)
        bell.ring()
        return result
    }

    /// Removes the database at `url`, with the files SQLite keeps beside one while it works and its links'
    /// pictures: left behind, they could give a new database its old rows back. Nothing there to remove is not an
    /// error. For a UI test's database only: the app never removes the real one.
    public static func remove(at url: URL) throws {
        for file in ["", "-journal", "-wal", "-shm"].map({ URL(filePath: url.path + $0) }) + [previewsFolder(of: url)] {
            guard FileManager.default.fileExists(atPath: file.path) else { continue }
            try FileManager.default.removeItem(at: file)
        }
    }
}
