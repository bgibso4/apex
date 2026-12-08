import Foundation
import GRDB
import Synchronization
import Testing
import Training

@testable import Store

/// The database's half of the backup (issue 224): a consistent copy of the whole of it, and a restore that puts a
/// copy back whole, never merged.
struct BackupStoreTests {
    private let folder = TemporaryFolder()
    private var copy: URL { folder.url.appending(path: "copy.sqlite") }

    @Test func aCopyHoldsEveryRowAndOpensAsADatabase() throws {
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.setEstimatedMax(200, kilograms: nil, for: "back-squat")

        try store.copy(to: copy)

        #expect(try Store(.file(copy)).estimatedMaxes() == ["back-squat": 200])
    }

    @Test func aRestorePutsTheCopyBackWholeAndNeverMerges() throws {
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.setEstimatedMax(200, kilograms: nil, for: "back-squat")
        try store.copy(to: copy)
        try store.setEstimatedMax(210, kilograms: nil, for: "back-squat")
        try store.setEstimatedMax(150, kilograms: nil, for: "bench-press")

        try store.restore(from: copy)

        #expect(try store.estimatedMaxes() == ["back-squat": 200])
    }

    @Test func aRestoreRingsNothing() throws {
        defer { folder.remove() }
        let bell = StorageBell()
        let store = try Store(.file(folder.database), bell: bell)
        try store.copy(to: copy)
        let rings = Rings()
        bell.listen { rings.count.withLock { $0 += 1 } }

        try store.restore(from: copy)

        #expect(rings.count.withLock { $0 } == 0)
    }

    @Test func aCopyFromANewerBuildIsRefusedAndTheDatabaseLeftAsItWas() throws {
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.setEstimatedMax(200, kilograms: nil, for: "back-squat")
        try store.copy(to: copy)
        var newer = Migrations.migrator
        newer.registerMigration("v999") { database in
            try database.execute(sql: "CREATE TABLE later (id TEXT PRIMARY KEY NOT NULL) STRICT")
        }
        try newer.migrate(try DatabaseQueue(path: copy.path))
        try store.setEstimatedMax(210, kilograms: nil, for: "back-squat")

        #expect(throws: StoreError.newerSchema) { try store.restore(from: copy) }

        #expect(try store.estimatedMaxes() == ["back-squat": 210])
    }

    @Test func aFileThatIsNotADatabaseIsRefusedAndTheDatabaseLeftAsItWas() throws {
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.setEstimatedMax(200, kilograms: nil, for: "back-squat")
        try Data("not a database".utf8).write(to: copy)

        #expect(throws: (any Error).self) { try store.restore(from: copy) }

        #expect(try store.estimatedMaxes() == ["back-squat": 200])
    }

    @Test func anOlderCopyWhoseMigrationFailsLeavesTheDatabaseAsItWas() throws {
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.setEstimatedMax(200, kilograms: nil, for: "back-squat")
        let older = try DatabaseQueue(path: copy.path)
        try Migrations.migrator.migrate(older, upTo: "v26")
        // v27 makes this table: there already, its migration fails.
        try older.write { try $0.execute(sql: "CREATE TABLE exercise_link_new (id TEXT) STRICT") }
        try older.close()

        #expect(throws: (any Error).self) { try store.restore(from: copy) }

        #expect(try store.estimatedMaxes() == ["back-squat": 200])
        #expect(try store.queue.read(Migrations.migrator.appliedMigrations) == Migrations.migrator.migrations)
    }

    @Test func anOlderCopyIsBroughtToThisBuildsSchema() throws {
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try FileManager.default.createDirectory(at: folder.url, withIntermediateDirectories: true)
        try Migrations.migrator.migrate(try DatabaseQueue(path: copy.path), upTo: "v20")

        try store.restore(from: copy)

        let applied = try store.queue.read(Migrations.migrator.appliedMigrations)
        #expect(applied == Migrations.migrator.migrations)
        #expect(try store.estimatedMaxes().isEmpty)
    }
}

/// The backup's engine over the real database on a temporary folder: a restore, its undo, and the undo's undo.
struct BackupOnTheStoreTests {
    private let folder = TemporaryFolder()

    @Test func aRestoreAndItsUndoGoBackAndForthOnTheRealDatabase() async throws {
        defer { folder.remove() }
        let bell = StorageBell()
        let store = try Store(.file(folder.database), bell: bell)
        let backups = Backups(
            database: store,
            destination: FolderDestination(folder: { [folder] in folder.url.appending(path: "copies") }),
            files: .init(besideDatabase: folder.database),
            bell: bell)
        try store.setEstimatedMax(200, kilograms: nil, for: "back-squat")
        try await backups.copyNow()
        try store.setEstimatedMax(210, kilograms: nil, for: "back-squat")

        try await backups.restore(try #require(try await backups.copies().first))
        #expect(try store.estimatedMaxes() == ["back-squat": 200])

        try await backups.undoRestore()
        #expect(try store.estimatedMaxes() == ["back-squat": 210])

        try await backups.undoRestore()
        #expect(try store.estimatedMaxes() == ["back-squat": 200])
    }
}

/// Counts a bell's rings.
private final class Rings: Sendable {
    let count = Mutex(0)
}
