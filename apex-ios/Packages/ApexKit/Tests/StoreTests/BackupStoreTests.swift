import Core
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

    // MARK: What a database holds (the copy page's table, Welcome back)

    @Test func anEmptyDatabaseHoldsNothing() throws {
        defer { folder.remove() }
        let store = try Store(.file(folder.database))

        #expect(try store.contents() == BackupContents(workouts: 0, runs: 0, programs: 0, latestWorkout: nil))
    }

    @Test func theContentsCountFinishedWorkoutsRunsAndProgramsAndTheLatestWorkoutsDay() throws {
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try fill(store)

        #expect(
            try store.contents()
                == BackupContents(
                    workouts: 2, runs: 1, programs: 1, latestWorkout: try #require(Day(iso: "2026-12-08"))))
    }

    @Test func aCopysContentsAreReadFromItsFile() throws {
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try fill(store)
        try store.copy(to: copy)
        try store.saveRun(LoggedRun(day: try #require(Day(iso: "2026-12-08")), meters: 5000, seconds: 1500))

        #expect(try store.contents(ofCopyAt: copy).runs == 1)
        #expect(try store.contents().runs == 2)
    }

    @Test func anOlderCopysContentsAreReadAfterItIsBroughtToThisBuildsSchema() throws {
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try FileManager.default.createDirectory(at: folder.url, withIntermediateDirectories: true)
        try Migrations.migrator.migrate(try DatabaseQueue(path: copy.path), upTo: "v20")

        #expect(
            try store.contents(ofCopyAt: copy)
                == BackupContents(workouts: 0, runs: 0, programs: 0, latestWorkout: nil))
    }

    @Test func aNewerCopysContentsAreRefused() throws {
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.copy(to: copy)
        var newer = Migrations.migrator
        newer.registerMigration("v999") { database in
            try database.execute(sql: "CREATE TABLE later (id TEXT PRIMARY KEY NOT NULL) STRICT")
        }
        try newer.migrate(try DatabaseQueue(path: copy.path))

        #expect(throws: StoreError.newerSchema) { try store.contents(ofCopyAt: copy) }
    }

    /// A run of Pillars with two finished workouts, the later on Dec 8 in New York, and one open; one logged run.
    private func fill(_ store: Store) throws {
        let zone = try #require(TimeZone(identifier: "America/New_York"))
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-11-29")))
        let sessions = ["upper", "lower", "full"]
        // 2026-12-07 23:30 UTC is Dec 7 in New York; 2026-12-09 01:00 UTC is still Dec 8 there.
        for (index, moment) in [1_796_686_200.0, 1_796_778_000].enumerated() {
            try store.startWorkout(
                week: 1, sessionID: sessions[index], at: Date(timeIntervalSince1970: moment), in: zone)
            try store.finishWorkout(at: Date(timeIntervalSince1970: moment + 3600))
        }
        try store.startWorkout(
            week: 1, sessionID: sessions[2], at: Date(timeIntervalSince1970: 1_796_790_000), in: zone)
        try store.saveRun(LoggedRun(day: try #require(Day(iso: "2026-12-06")), meters: 5000, seconds: 1500))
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
