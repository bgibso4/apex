import Core
import Foundation
import GRDB
import Store
import Testing
import Training

/// How the day a run's week opens on is chosen: Change schedule's write, and the read that gives a run its choices.
struct ProgramWeekStartTests {
    /// Save: the run the app is on gets the choice, with the day it was made.
    @Test func choosingWritesTheDayOfTheWeekAndTheDayItWasChosen() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let clock = try Clock(["2026-08-03T09:00:00.000Z", "2026-08-20T10:00:00.000Z"])
        let store = try Store(.file(folder.database), now: clock.now)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        try store.chooseWeekStart(.wednesday, on: try day("2026-08-20"))

        #expect(try store.currentRun() == pillars(choices: [(.wednesday, "2026-08-20")]))
        let row = try #require(try choices(in: folder).first)
        #expect((row["run_id"] as String) == (try runs(in: folder).first?["id"] as String?))
        #expect((row["weekday"] as String) == "wednesday")
        #expect((row["created_at"] as String) == "2026-08-20T10:00:00.000Z")
        #expect((row["updated_at"] as String) == "2026-08-20T10:00:00.000Z")
    }

    @Test(arguments: Weekday.allCases)
    func everyDayOfTheWeekIsReadBackAsItWasChosen(weekday: Weekday) throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        try store.chooseWeekStart(weekday, on: try day("2026-08-20"))

        #expect(try store.currentRun()?.weekStarts.map(\.weekday) == [weekday])
    }

    /// Killed and launched again: the choice is in the file.
    @Test func aChoiceSurvivesClosingTheFile() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let first = try Store(.file(folder.database))
        try first.startRun(of: "pillars", on: try day("2026-08-03"))
        try first.chooseWeekStart(.wednesday, on: try day("2026-08-20"))

        #expect(try Store(.file(folder.database)).currentRun() == pillars(choices: [(.wednesday, "2026-08-20")]))
    }

    /// A day has one choice, the last: its row is changed in place, and says when.
    @Test func chosenAgainOnOneDayItIsTheLaterOne() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let clock = try Clock(["2026-08-03T09:00:00.000Z", "2026-08-20T10:00:00.000Z", "2026-08-20T10:05:00.000Z"])
        let store = try Store(.file(folder.database), now: clock.now)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.chooseWeekStart(.wednesday, on: try day("2026-08-20"))

        try store.chooseWeekStart(.tuesday, on: try day("2026-08-20"))

        #expect(try store.currentRun() == pillars(choices: [(.tuesday, "2026-08-20")]))
        let row = try #require(try choices(in: folder).first)
        #expect(try choices(in: folder).count == 1)
        #expect((row["created_at"] as String) == "2026-08-20T10:00:00.000Z")
        #expect((row["updated_at"] as String) == "2026-08-20T10:05:00.000Z")
    }

    /// A phone whose clock was ahead when he first chose that day, and right when he chose again: the row never
    /// says it changed before it was made.
    @Test func aChangedChoicesChangeIsNeverBeforeItsMaking() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let clock = try Clock(["2026-08-03T09:00:00.000Z", "2026-08-20T10:00:00.000Z", "2026-08-20T08:00:00.000Z"])
        let store = try Store(.file(folder.database), now: clock.now)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.chooseWeekStart(.wednesday, on: try day("2026-08-20"))

        try store.chooseWeekStart(.tuesday, on: try day("2026-08-20"))

        let row = try #require(try choices(in: folder).first)
        #expect((row["weekday"] as String) == "tuesday")
        #expect((row["updated_at"] as String) == "2026-08-20T10:00:00.000Z")
    }

    @Test func theRunsChoicesAreReadInTheOrderTheyWereMade() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        try store.chooseWeekStart(.wednesday, on: try day("2026-08-20"))
        try store.chooseWeekStart(.friday, on: try day("2026-09-03"))
        try store.chooseWeekStart(.sunday, on: try day("2026-09-20"))

        #expect(
            try store.currentRun()
                == pillars(choices: [
                    (.wednesday, "2026-08-20"), (.friday, "2026-09-03"), (.sunday, "2026-09-20"),
                ]))
    }

    @Test func choosingWithNoRunChangesNothing() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))

        try store.chooseWeekStart(.wednesday, on: try day("2026-08-20"))

        #expect(try choices(in: folder).isEmpty)
    }

    /// Review focus: the write is held to the run the app is on. A run that ended keeps the choices it had and
    /// gets no other, and the next run starts with none: its week is its program's again.
    @Test func choosingNeverReachesARunThatHasEnded() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        // Dated after the next run's choice below: a choice is held to its own run's days, never another's.
        try store.chooseWeekStart(.wednesday, on: try day("2026-09-20"))
        try store.endRun(on: try day("2026-08-25"))

        try store.chooseWeekStart(.friday, on: try day("2026-08-26"))

        #expect(try choices(in: folder).map { $0["weekday"] as String } == ["wednesday"])

        try store.startRun(of: "summit", on: try day("2026-08-27"))
        #expect(try store.currentRun() == ProgramRun(programID: "summit", startedOn: try day("2026-08-27")))

        try store.chooseWeekStart(.friday, on: try day("2026-08-28"))
        let ids = try runs(in: folder).map { $0["id"] as String }
        #expect(try choices(in: folder).map { $0["run_id"] as String } == ids)
        #expect(
            try store.currentRun()?.weekStarts
                == [ProgramWeekStart(weekday: .friday, chosenOn: try day("2026-08-28"))])
    }

    /// A phone whose date went back since the run began: the choice is dated the run's first day.
    @Test func aChoiceIsNeverDatedBeforeItsRunsFirstDay() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        try store.chooseWeekStart(.wednesday, on: try day("2026-08-01"))

        #expect(try store.currentRun() == pillars(choices: [(.wednesday, "2026-08-03")]))
    }

    /// And one whose date went back since the last choice: that choice is the one changed, so none ever looks
    /// older than the one before it.
    @Test func aChoiceIsNeverDatedBeforeTheRunsLastChoice() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.chooseWeekStart(.wednesday, on: try day("2026-08-10"))
        try store.chooseWeekStart(.friday, on: try day("2026-08-20"))

        try store.chooseWeekStart(.sunday, on: try day("2026-08-15"))

        #expect(try store.currentRun() == pillars(choices: [(.wednesday, "2026-08-10"), (.sunday, "2026-08-20")]))
    }

    /// Review: and one whose date went back across a resume: the choice is dated the day he resumed, never
    /// inside the pause he came back from, where it would count from the week he paused in.
    @Test func aChoiceIsNeverDatedBeforeTheRunWasLastResumed() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-10"))
        try store.resumeRun(on: try day("2026-08-12"))
        try store.pauseRun(on: try day("2026-08-21"))
        try store.resumeRun(on: try day("2026-09-01"))

        try store.chooseWeekStart(.wednesday, on: try day("2026-08-31"))

        #expect(
            try store.currentRun()?.weekStarts
                == [ProgramWeekStart(weekday: .wednesday, chosenOn: try day("2026-09-01"))])
    }

    @Test func pausingResumingAndEndingLeaveTheChoicesAsTheyWere() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.chooseWeekStart(.wednesday, on: try day("2026-08-20"))
        let before = try choices(in: folder).map(values)

        try store.pauseRun(on: try day("2026-08-21"))
        try store.resumeRun(on: try day("2026-08-25"))
        #expect(try store.currentRun()?.weekStarts.map(\.weekday) == [.wednesday])
        try store.endRun(on: try day("2026-08-26"))

        #expect(try choices(in: folder).map(values) == before)
    }

    /// The table's check is on the shape, for the day of a choice as for a run's.
    @Test func aDayOfAChoiceThatIsNotADayIsReported() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try insert(weekday: "wednesday", chosenOn: "2026-13-45", in: folder)

        #expect(throws: StoreError.notADay("2026-13-45")) { try store.currentRun() }
    }

    /// The table holds the day of the week to the seven. A file that got past its check (a restore from a tool
    /// that ignores checks) is reported, never read as some day.
    @Test func aDayOfTheWeekThatIsNoneIsReported() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try insert(weekday: "someday", chosenOn: "2026-08-20", ignoringChecks: true, in: folder)

        #expect(throws: StoreError.notAWeekday("someday")) { try store.currentRun() }
    }

    /// A choice written straight into the file, of the one run it holds: what the store's own statements cannot be
    /// made to write.
    private func insert(
        weekday: String, chosenOn: String, ignoringChecks: Bool = false, in folder: TemporaryFolder
    ) throws {
        try DatabaseQueue(path: folder.database.path).writeWithoutTransaction { database in
            if ignoringChecks { try database.execute(sql: "PRAGMA ignore_check_constraints = ON") }
            try database.execute(
                sql: """
                    INSERT INTO program_week_start (id, run_id, weekday, chosen_on, created_at, updated_at)
                    SELECT '00000000-0000-4000-8000-000000000001', id, ?, ?,
                        '2026-08-20T14:03:27.123Z', '2026-08-20T14:03:27.123Z'
                    FROM program_run
                    """,
                arguments: [weekday, chosenOn]
            )
        }
    }

    /// Every choice in the file, in the order the rows went in.
    private func choices(in folder: TemporaryFolder) throws -> [Row] {
        try DatabaseQueue(path: folder.database.path).read { database in
            try Row.fetchAll(database, sql: "SELECT * FROM program_week_start ORDER BY rowid")
        }
    }

    /// A row as its columns' values in order.
    private func values(_ row: Row) -> [String] {
        row.databaseValues.map(\.description)
    }

    private func runs(in folder: TemporaryFolder) throws -> [Row] {
        try DatabaseQueue(path: folder.database.path).read { database in
            try Row.fetchAll(database, sql: "SELECT * FROM program_run ORDER BY rowid")
        }
    }

    /// The run every test starts, with `choices`.
    private func pillars(choices: [(Weekday, String)]) throws -> ProgramRun {
        ProgramRun(
            programID: "pillars",
            startedOn: try day("2026-08-03"),
            weekStarts: try choices.map { ProgramWeekStart(weekday: $0.0, chosenOn: try day($0.1)) }
        )
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
