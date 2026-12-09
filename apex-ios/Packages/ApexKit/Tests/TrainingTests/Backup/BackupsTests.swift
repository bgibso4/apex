import Foundation
import Synchronization
import Testing

@testable import Training

/// The backup's engine (issue 224) on a temporary folder: copies made by themselves, the oldest removed, a restore
/// with its undo, and every failure kept in its status.
struct BackupsTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "apex-backups-\(UUID().uuidString)")
    private var folder: URL { root.appending(path: "iCloud Documents") }
    private let database = TextDatabase("first")
    private let bell = StorageBell()
    private let clock = Clock(Date(timeIntervalSince1970: 1_796_679_015))
    /// The phone's side: the kept-aside database and the status beside the database, as in Application Support,
    /// and a work folder of this test's own.
    private var files: Backups.Files {
        Backups.Files(
            keptAside: root.appending(path: "phone/apex-before-restore.sqlite"),
            status: root.appending(path: "phone/apex-backup.json"),
            work: root.appending(path: "work"))
    }

    init() throws {
        try FileManager.default.createDirectory(at: root.appending(path: "phone"), withIntermediateDirectories: true)
    }

    private func backups(destination: (any BackupDestination)? = nil) -> Backups {
        Backups(
            database: database,
            destination: destination ?? FolderDestination(folder: { [folder] in folder }),
            files: files,
            bell: bell,
            now: { [clock] in clock.now },
            calendar: Calendar(identifier: .gregorian))
    }

    private func removeRoot() {
        // try? because a test that failed before it made the folder has nothing to remove.
        try? FileManager.default.removeItem(at: root)
    }

    private func folderNames() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }

    @Test func nothingChangedMakesNoCopyOnGoingToTheBackground() async throws {
        defer { removeRoot() }
        let backups = backups()
        await backups.copy(on: .wentToBackground)
        #expect(try await backups.copies().isEmpty)
    }

    @Test func aWriteThenGoingToTheBackgroundMakesOneDatedCopy() async throws {
        defer { removeRoot() }
        let backups = backups()
        bell.ring()

        await backups.copy(on: .wentToBackground)
        await backups.copy(on: .wentToBackground)

        #expect(try folderNames() == ["apex-2026-12-07T21-30-15.000Z.sqlite"])
        #expect(
            try String(contentsOf: folder.appending(path: "apex-2026-12-07T21-30-15.000Z.sqlite"), encoding: .utf8)
                == "first")
        #expect(backups.status == BackupStatus(lastCopy: clock.now))
    }

    @Test func finishingAWorkoutMakesACopyAndNeverWritesOverTheLast() async throws {
        defer { removeRoot() }
        let backups = backups()
        await backups.copy(on: .workoutFinished)
        clock.advance(by: 60)
        database.text.withLock { $0 = "second" }
        await backups.copy(on: .workoutFinished)

        let copies = try await backups.copies()
        #expect(copies.map(\.name) == ["apex-2026-12-07T21-31-15.000Z.sqlite", "apex-2026-12-07T21-30-15.000Z.sqlite"])
        #expect(copies.map(\.bytes) == [6, 5])
    }

    @Test func pastTheNewestTenTheOldestAreRemovedAndOtherFilesLeftAlone() async throws {
        defer { removeRoot() }
        let backups = backups()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data().write(to: folder.appending(path: "notes.txt"))
        for _ in 0..<11 {
            try await backups.copyNow()
            clock.advance(by: 1)
        }
        // Eleven on one day: the newest ten stay, and the eleventh is not its day's newest.
        #expect(try folderNames().count == 11)
        #expect(try folderNames().contains("notes.txt"))
        #expect(try !folderNames().contains("apex-2026-12-07T21-30-15.000Z.sqlite"))
    }

    @Test func aFailedCopyIsKeptInTheStatusWithItsReasonAndSurvivesARelaunch() async throws {
        defer { removeRoot() }
        let unavailable = FolderDestination(folder: { throw BackupFailure.iCloudUnavailable })
        let backups = backups(destination: unavailable)

        await backups.copy(on: .workoutFinished)

        let failed = BackupStatus(
            lastFailure: .init(failedAt: clock.now, reason: "iCloud Drive is off, or no one is signed in to iCloud."))
        #expect(backups.status == failed)
        #expect(self.backups(destination: unavailable).status == failed)
    }

    @Test func aFailedCopyLeavesItsChangesForTheNext() async throws {
        defer { removeRoot() }
        let flaky = Flaky(FolderDestination(folder: { [folder] in folder }))
        let backups = backups(destination: flaky)
        bell.ring()
        flaky.fails.withLock { $0 = true }
        await backups.copy(on: .wentToBackground)
        flaky.fails.withLock { $0 = false }

        await backups.copy(on: .wentToBackground)

        #expect(try await backups.copies().count == 1)
    }

    @Test func aCopysWorkFileGoesOnceItIsMovedIn() async throws {
        defer { removeRoot() }
        let backups = backups()
        try await backups.copyNow()
        #expect(try FileManager.default.contentsOfDirectory(atPath: files.work.path).isEmpty)
    }

    @Test func aCopyWhoseTimeRanOutIsNeverMovedInAndItsChangesWait() async throws {
        defer { removeRoot() }
        let backups = backups()
        bell.ring()

        await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            await backups.copy(on: .wentToBackground)
        }.value

        #expect(try await backups.copies().isEmpty)
        #expect(backups.status == BackupStatus())
        await backups.copy(on: .wentToBackground)
        #expect(try await backups.copies().count == 1)
    }

    @Test func aCopyOnlyInTheCloudIsListedUnderItsOwnName() async throws {
        defer { removeRoot() }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data().write(to: folder.appending(path: ".apex-2026-12-07T21-30-15.000Z.sqlite.icloud"))

        let copies = try await backups().copies()

        #expect(copies.map(\.name) == ["apex-2026-12-07T21-30-15.000Z.sqlite"])
    }

    @Test func aRestorePutsTheCopyBackKeepsTheOldAsideAndRingsOnce() async throws {
        defer { removeRoot() }
        let backups = backups()
        try await backups.copyNow()
        database.text.withLock { $0 = "later" }
        let rings = Rings()
        bell.listen { rings.count.withLock { $0 += 1 } }

        try await backups.restore(try #require(try await backups.copies().first))

        #expect(database.text.withLock { $0 } == "first")
        #expect(backups.canUndoRestore)
        #expect(rings.count.withLock { $0 } == 1)
    }

    @Test func undoPutsBackWhatTheRestoreReplacedAndCanItselfBeUndone() async throws {
        defer { removeRoot() }
        let backups = backups()
        try await backups.copyNow()
        database.text.withLock { $0 = "later" }
        try await backups.restore(try #require(try await backups.copies().first))

        try await backups.undoRestore()
        #expect(database.text.withLock { $0 } == "later")

        try await backups.undoRestore()
        #expect(database.text.withLock { $0 } == "first")
    }

    @Test func aRefusedRestoreChangesNothingAndKeepsTheLastUndo() async throws {
        defer { removeRoot() }
        let backups = backups()
        try await backups.copyNow()
        database.text.withLock { $0 = "later" }
        try await backups.restore(try #require(try await backups.copies().first))
        database.refuses.withLock { $0 = true }

        await #expect(throws: TextDatabase.Refused.self) {
            try await backups.restore(try #require(try await backups.copies().first))
        }

        database.refuses.withLock { $0 = false }
        try await backups.undoRestore()
        #expect(database.text.withLock { $0 } == "later")
    }

    @Test func aRestoreIsKeptInTheStatusWithItsCopyAndItsTimeAndSurvivesARelaunch() async throws {
        defer { removeRoot() }
        let backups = backups()
        try await backups.copyNow()
        let copy = try #require(try await backups.copies().first)
        clock.advance(by: 600)

        try await backups.restore(copy)

        let restored = BackupStatus.Restore(copyMadeAt: copy.madeAt, restoredAt: clock.now)
        #expect(backups.status.lastRestore == restored)
        #expect(self.backups().status.lastRestore == restored)
    }

    @Test func undoTakesTheRestoreOutOfTheStatus() async throws {
        defer { removeRoot() }
        let backups = backups()
        try await backups.copyNow()
        try await backups.restore(try #require(try await backups.copies().first))

        try await backups.undoRestore()

        #expect(backups.status.lastRestore == nil)
        #expect(backups.status.lastCopy == clock.now)
    }

    @Test func aRefusedRestoreIsNotKeptInTheStatus() async throws {
        defer { removeRoot() }
        let backups = backups()
        try await backups.copyNow()
        database.refuses.withLock { $0 = true }

        await #expect(throws: TextDatabase.Refused.self) {
            try await backups.restore(try #require(try await backups.copies().first))
        }

        #expect(backups.status.lastRestore == nil)
    }

    @Test func aCopysContentsAreReadFromTheCopyFetchedAndThePhonesFromTheDatabase() async throws {
        defer { removeRoot() }
        let backups = backups()
        try await backups.copyNow()
        database.text.withLock { $0 = "later on" }

        let copy = try #require(try await backups.copies().first)

        #expect(try await backups.contents(of: copy).workouts == "first".count)
        #expect(try await backups.contents().workouts == "later on".count)
        #expect(try FileManager.default.contentsOfDirectory(atPath: files.work.path).isEmpty)
    }

    @Test func undoWithNothingKeptAsideSaysSo() async throws {
        defer { removeRoot() }
        await #expect(throws: BackupFailure.nothingToUndo) { try await backups().undoRestore() }
    }
}

/// A database that is one piece of text: its copy is a file holding the text.
private final class TextDatabase: DatabaseCopies {
    struct Refused: Error {}

    let text: Mutex<String>
    /// Whether a restore is refused, as a newer copy's is.
    let refuses = Mutex(false)

    init(_ text: String) {
        self.text = Mutex(text)
    }

    func copy(to file: URL) throws {
        try text.withLock { $0 }.write(to: file, atomically: false, encoding: .utf8)
    }

    func restore(from file: URL) throws {
        guard !refuses.withLock({ $0 }) else { throw Refused() }
        let restored = try String(contentsOf: file, encoding: .utf8)
        text.withLock { $0 = restored }
    }

    /// As many workouts as the text has letters.
    func contents() throws -> BackupContents {
        Self.contents(text.withLock { $0 })
    }

    func contents(ofCopyAt file: URL) throws -> BackupContents {
        Self.contents(try String(contentsOf: file, encoding: .utf8))
    }

    private static func contents(_ text: String) -> BackupContents {
        BackupContents(workouts: text.count, runs: 0, programs: 0, latestWorkout: nil)
    }
}

/// A folder whose save fails while `fails` holds.
private final class Flaky: BackupDestination {
    let fails = Mutex(false)
    private let folder: FolderDestination

    init(_ folder: FolderDestination) {
        self.folder = folder
    }

    func save(_ file: URL, as name: String) throws {
        if fails.withLock({ $0 }) { throw BackupFailure.full }
        try folder.save(file, as: name)
    }

    func copies() throws -> [BackupCopy] { try folder.copies() }
    func fetch(_ copy: BackupCopy, to file: URL) throws { try folder.fetch(copy, to: file) }
    func remove(_ copy: BackupCopy) throws { try folder.remove(copy) }
}

private final class Clock: Sendable {
    private let moment: Mutex<Date>

    init(_ moment: Date) {
        self.moment = Mutex(moment)
    }

    var now: Date { moment.withLock { $0 } }

    func advance(by seconds: TimeInterval) {
        moment.withLock { $0 = $0.addingTimeInterval(seconds) }
    }
}

private final class Rings: Sendable {
    let count = Mutex(0)
}
