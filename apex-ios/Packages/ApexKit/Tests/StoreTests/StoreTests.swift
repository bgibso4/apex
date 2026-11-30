import Core
import Foundation
import GRDB
import Store
import Testing
import Training

struct StoreTests {
    @Test func aNewStoreHasNoRun() throws {
        #expect(try Store(.inMemory).currentRun() == nil)
    }

    @Test func aStartedRunIsTheCurrentOne() throws {
        let store = try Store(.inMemory)

        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        #expect(try store.currentRun() == ProgramRun(programID: "pillars", startedOn: try day("2026-08-03")))
    }

    /// Starting a program ends the one the app was on, that day, in the same change. The ended row says it changed.
    @Test func startingARunEndsTheOneBeforeItThatDay() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let clock = try Clock(["2026-08-03T09:00:00.000Z", "2026-08-20T10:00:00.000Z"])
        let store = try Store(.file(folder.database), now: clock.now)

        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.startRun(of: "summit", on: try day("2026-08-20"))

        #expect(try store.currentRun() == ProgramRun(programID: "summit", startedOn: try day("2026-08-20")))
        let rows = try runs(in: folder)
        #expect(rows.map { $0["program_id"] as String } == ["pillars", "summit"])
        #expect(rows.map { $0["ended_on"] as String? } == ["2026-08-20", nil])
        #expect(rows.map { $0["updated_at"] as String } == ["2026-08-20T10:00:00.000Z", "2026-08-20T10:00:00.000Z"])
    }

    /// One change: a start that cannot be written leaves the run the app was on as it was. An empty program id is
    /// refused by the table, after the run before it would have been ended.
    @Test func aStartThatCannotBeWrittenEndsNothing() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        #expect(throws: (any Error).self) { try store.startRun(of: "", on: try day("2026-08-20")) }

        #expect(try store.currentRun() == ProgramRun(programID: "pillars", startedOn: try day("2026-08-03")))
    }

    /// A phone whose clock was ahead when a run was made, and right when it ended: the row still never says it
    /// changed before it was made, which the table would refuse.
    @Test func anEndedRunsChangeIsNeverBeforeItsMaking() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let clock = try Clock(["2026-08-03T10:00:00.000Z", "2026-08-03T09:00:00.000Z"])
        let store = try Store(.file(folder.database), now: clock.now)

        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.startRun(of: "summit", on: try day("2026-08-03"))

        let first = try #require(try runs(in: folder).first { ($0["program_id"] as String) == "pillars" })
        #expect((first["ended_on"] as String?) == "2026-08-03")
        #expect((first["updated_at"] as String) == "2026-08-03T10:00:00.000Z")
    }

    /// The current run is the one that has not ended, never the newest by a clock: here the last start is made
    /// with the earliest instant, and two are made in the same one.
    @Test func aRunMadeBeforeTheCurrentOneIsNeverCurrentAgain() throws {
        let clock = try Clock(["2026-11-08T09:00:00.000Z", "2026-11-08T09:00:00.000Z", "2026-02-23T09:00:00.000Z"])
        let store = try Store(.inMemory, now: clock.now)

        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.startRun(of: "pillars-hypertrophy", on: try day("2026-11-08"))
        try store.startRun(of: "functional-athlete", on: try day("2026-11-08"))

        #expect(try store.currentRun()?.programID == "functional-athlete")
    }

    /// A moment is written to the nearest millisecond, so one read back and written again is the same text.
    @Test func aMomentIsWrittenAsTheMillisecondItIs() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let instants = [
            "000", "001", "002", "003", "007", "009", "010", "099", "100", "123", "499", "500", "998", "999",
        ]
        .map { "2026-08-20T14:03:27.\($0)Z" }
        let store = try Store(.file(folder.database), now: try Clock(instants).now)
        for _ in instants { try store.startRun(of: "pillars", on: try day("2026-08-03")) }

        let written = try DatabaseQueue(path: folder.database.path).read { database in
            try String.fetchAll(database, sql: "SELECT created_at FROM program_run ORDER BY created_at")
        }
        #expect(written == instants)
    }

    @Test func aRunSurvivesClosingTheFile() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }

        try Store(.file(folder.database)).startRun(of: "pillars-hypertrophy", on: try day("2026-11-08"))

        let run = ProgramRun(programID: "pillars-hypertrophy", startedOn: try day("2026-11-08"))
        #expect(try Store(.file(folder.database)).currentRun() == run)
    }

    @Test func aRunIsWrittenWithAnIdOfItsOwnAndTheInstantItWasMade() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let clock = try Clock(["2026-08-20T14:03:27.123Z", "2026-08-21T07:00:00.000Z"])
        let store = try Store(.file(folder.database), now: clock.now)

        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.startRun(of: "pillars", on: try day("2026-08-24"))

        let rows = try runs(in: folder)
        let ids = rows.map { $0["id"] as String }
        // A UUID as the RFC writes it: lowercase, so two spellings of one id never differ as text.
        #expect(ids.allSatisfy { UUID(uuidString: $0) != nil && $0 == $0.lowercased() && $0.count == 36 })
        #expect(Set(ids).count == 2)
        // UTC, to the millisecond, and the same for both columns on a row nothing has changed: the second run.
        #expect(rows.map { $0["created_at"] as String } == ["2026-08-20T14:03:27.123Z", "2026-08-21T07:00:00.000Z"])
        #expect((rows[1]["updated_at"] as String) == "2026-08-21T07:00:00.000Z")
    }

    /// What a UI test starts from: the database it wrote to last time, gone.
    @Test func aRemovedDatabaseStartsEmpty() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        try Store(.file(folder.database)).startRun(of: "pillars", on: try day("2026-08-03"))

        try Store.remove(at: folder.database)

        let left = try FileManager.default.contentsOfDirectory(atPath: folder.database.deletingLastPathComponent().path)
        #expect(left == [])
        #expect(try Store(.file(folder.database)).currentRun() == nil)
    }

    /// SQLite keeps files beside the database while it works (`-journal`, `-wal`, `-shm`). A database removed
    /// without them could be given back its old rows.
    @Test func removingADatabaseRemovesTheFilesSQLiteKeepsBesideIt() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        _ = try Store(.file(folder.database))
        let beside = ["-journal", "-wal", "-shm"].map { URL(filePath: folder.database.path + $0) }
        for file in beside { try Data("left behind".utf8).write(to: file) }
        let other = folder.database.deletingLastPathComponent().appending(path: "other.sqlite")
        try Data("not ours".utf8).write(to: other)

        try Store.remove(at: folder.database)

        let left = try FileManager.default.contentsOfDirectory(atPath: folder.database.deletingLastPathComponent().path)
        #expect(left == ["other.sqlite"])
    }

    @Test func removingWhatIsNotThereIsNotAnError() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }

        try Store.remove(at: folder.database)
    }

    /// What the app shows at launch rests on this: a file that is no database is an error to catch, never a trap.
    @Test func aFileThatIsNotADatabaseIsRefused() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        try FileManager.default.createDirectory(
            at: folder.database.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not a database, and longer than a database's first page header".utf8).write(to: folder.database)

        #expect(throws: (any Error).self) { try Store(.file(folder.database)) }
    }

    @Test func aFolderWhereTheDatabaseShouldBeIsRefused() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        try FileManager.default.createDirectory(at: folder.database, withIntermediateDirectories: true)

        #expect(throws: (any Error).self) { try Store(.file(folder.database)) }
    }

    /// The reason is shown on the phone as it is, so each of the store's own errors says what happened.
    @Test func theStoresOwnErrorsSayWhatHappened() {
        #expect(
            String(describing: StoreError.newerSchema)
                == "A newer build of the app has changed this database, and this build cannot use it.")
        #expect(
            String(describing: StoreError.notADay("2026-13-45"))
                == "The database holds a day that no calendar has: 2026-13-45")
        #expect(
            String(describing: StoreError.notAWeekday("someday"))
                == "The database holds a day of the week that no week has: someday")
    }

    /// The table's check is on the shape. A day with that shape that no calendar has gets past it.
    @Test func aDayThatIsNotADayIsReported() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        _ = try Store(.file(folder.database))
        try DatabaseQueue(path: folder.database.path).write { database in
            try database.execute(
                sql: """
                    INSERT INTO program_run (id, program_id, started_on, created_at, updated_at)
                    VALUES ('0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b', 'pillars', '2026-13-45',
                            '2026-08-20T14:03:27.123Z', '2026-08-20T14:03:27.123Z')
                    """
            )
        }
        let store = try Store(.file(folder.database))

        #expect(throws: StoreError.notADay("2026-13-45")) { try store.currentRun() }
    }

    /// Every run in the file, in the order they were made.
    private func runs(in folder: TemporaryFolder) throws -> [Row] {
        try DatabaseQueue(path: folder.database.path).read { database in
            try Row.fetchAll(database, sql: "SELECT * FROM program_run ORDER BY created_at, rowid")
        }
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
