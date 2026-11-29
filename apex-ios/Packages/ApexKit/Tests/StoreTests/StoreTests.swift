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

    /// Newest by when it was made, not by the order the rows went in: rows have no order of their own once two
    /// copies of the data are brought together. The run made last goes in second of three, so neither the first
    /// row nor the last row is the answer by accident.
    @Test func theRunMadeLastIsTheCurrentOne() throws {
        let clock = try Clock(["2026-08-03T09:00:00.000Z", "2026-11-08T09:00:00.000Z", "2026-02-23T09:00:00.000Z"])
        let store = try Store(.inMemory, now: clock.now)

        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.startRun(of: "pillars-hypertrophy", on: try day("2026-11-08"))
        try store.startRun(of: "functional-athlete", on: try day("2026-02-23"))

        #expect(try store.currentRun()?.programID == "pillars-hypertrophy")
    }

    /// Two runs made in the same millisecond have no newest. The answer is then the same every time: the greater id.
    @Test func runsMadeInTheSameInstantGiveTheSameAnswerEveryTime() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database), now: try Clock(["2026-08-20T14:03:27.123Z"]).now)
        for program in ["one", "two", "three", "four", "five", "six"] {
            try store.startRun(of: program, on: try day("2026-08-03"))
        }

        let ofTheGreatestId = try DatabaseQueue(path: folder.database.path).read { database in
            try String.fetchOne(database, sql: "SELECT program_id FROM program_run ORDER BY id DESC LIMIT 1")
        }
        #expect(try store.currentRun()?.programID == ofTheGreatestId)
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

        let rows = try DatabaseQueue(path: folder.database.path).read { database in
            try Row.fetchAll(database, sql: "SELECT id, created_at, updated_at FROM program_run ORDER BY created_at")
        }
        let ids = rows.map { $0["id"] as String }
        // A UUID as the RFC writes it: lowercase, so two spellings of one id never differ as text.
        #expect(ids.allSatisfy { UUID(uuidString: $0) != nil && $0 == $0.lowercased() && $0.count == 36 })
        #expect(Set(ids).count == 2)
        // UTC, to the millisecond, and the same for both columns on a row nothing has changed.
        #expect(rows.map { $0["created_at"] as String } == ["2026-08-20T14:03:27.123Z", "2026-08-21T07:00:00.000Z"])
        #expect(rows.map { $0["updated_at"] as String } == ["2026-08-20T14:03:27.123Z", "2026-08-21T07:00:00.000Z"])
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

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
