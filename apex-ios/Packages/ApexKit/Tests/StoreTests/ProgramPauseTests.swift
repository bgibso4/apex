import Core
import Foundation
import GRDB
import Store
import Testing
import Training

/// How a run is paused and resumed: Pause program's write, Resume program's, and the read that gives a run its
/// pauses.
struct ProgramPauseTests {
    /// Pause program: the run the app is on gets a pause that has not been resumed, and is still the run it is on.
    @Test func pausingTheRunWritesAPauseNotYetResumed() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let clock = try Clock(["2026-08-03T09:00:00.000Z", "2026-08-20T10:00:00.000Z"])
        let store = try Store(.file(folder.database), now: clock.now)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        try store.pauseRun(on: try day("2026-08-20"))

        #expect(try store.currentRun() == pillars(pauses: [pause("2026-08-20")]))
        let row = try #require(try pauses(in: folder).first)
        #expect((row["run_id"] as String) == (try runs(in: folder).first?["id"] as String?))
        #expect((row["created_at"] as String) == "2026-08-20T10:00:00.000Z")
        #expect((row["updated_at"] as String) == "2026-08-20T10:00:00.000Z")
    }

    /// Resume program: the pause gets its last day, and the row says it changed.
    @Test func resumingGivesThePauseTheDay() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let clock = try Clock(["2026-08-03T09:00:00.000Z", "2026-08-20T10:00:00.000Z", "2026-08-25T11:00:00.000Z"])
        let store = try Store(.file(folder.database), now: clock.now)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))

        try store.resumeRun(on: try day("2026-08-25"))

        #expect(try store.currentRun() == pillars(pauses: [pause("2026-08-20", "2026-08-25")]))
        let row = try #require(try pauses(in: folder).first)
        #expect((row["created_at"] as String) == "2026-08-20T10:00:00.000Z")
        #expect((row["updated_at"] as String) == "2026-08-25T11:00:00.000Z")
    }

    /// A phone whose clock was ahead when he paused, and right when he resumed: the row never says it changed
    /// before it was made, which the table would refuse.
    @Test func aResumedPausesChangeIsNeverBeforeItsMaking() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let clock = try Clock(["2026-08-03T09:00:00.000Z", "2026-08-20T10:00:00.000Z", "2026-08-20T09:00:00.000Z"])
        let store = try Store(.file(folder.database), now: clock.now)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))

        try store.resumeRun(on: try day("2026-08-20"))

        #expect(try pauses(in: folder).map { $0["updated_at"] as String } == ["2026-08-20T10:00:00.000Z"])
    }

    @Test func aRunCanBePausedAgainAfterItWasResumed() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))
        try store.resumeRun(on: try day("2026-08-25"))

        try store.pauseRun(on: try day("2026-09-10"))

        #expect(
            try store.currentRun() == pillars(pauses: [pause("2026-08-20", "2026-08-25"), pause("2026-09-10")]))
    }

    /// A run's pauses are read in the order they began, whatever order the rows went in, and of two that began on
    /// one day the one made first.
    @Test func theRunsPausesAreReadInTheOrderTheyBegan() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try insert(
            [
                PauseRow(id: "c", paused: "2026-09-10", resumed: "2026-09-12", made: "2026-01-01T09:00:00.000Z"),
                PauseRow(id: "b", paused: "2026-08-20", resumed: "2026-08-25", made: "2026-09-30T09:00:00.000Z"),
                PauseRow(id: "a", paused: "2026-08-20", resumed: "2026-08-20", made: "2026-08-20T09:00:00.000Z"),
            ], in: folder)

        #expect(
            try store.currentRun()?.pauses == [
                pause("2026-08-20", "2026-08-20"), pause("2026-08-20", "2026-08-25"), pause("2026-09-10", "2026-09-12"),
            ])
    }

    /// Asked twice: the run is paused once, since the day of the first tap.
    @Test func pausingAPausedRunChangesNothing() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))

        try store.pauseRun(on: try day("2026-08-22"))

        #expect(try store.currentRun() == pillars(pauses: [pause("2026-08-20")]))
    }

    @Test func pausingOrResumingWithNoRunChangesNothing() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))

        try store.pauseRun(on: try day("2026-08-20"))
        try store.resumeRun(on: try day("2026-08-25"))

        #expect(try pauses(in: folder).isEmpty)
        #expect(try store.currentRun() == nil)
    }

    /// Asked twice, or of a run that is not paused: the pause keeps the day he came back, and no row says it
    /// changed.
    @Test func resumingARunThatIsNotPausedChangesNothing() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        // One instant for each of the five calls, the two that resume nothing included.
        let clock = try Clock([
            "2026-08-03T09:00:00.000Z", "2026-08-04T09:00:00.000Z", "2026-08-20T10:00:00.000Z",
            "2026-08-25T11:00:00.000Z", "2026-08-30T12:00:00.000Z",
        ])
        let store = try Store(.file(folder.database), now: clock.now)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.resumeRun(on: try day("2026-08-04"))
        #expect(try pauses(in: folder).isEmpty)
        try store.pauseRun(on: try day("2026-08-20"))
        try store.resumeRun(on: try day("2026-08-25"))

        try store.resumeRun(on: try day("2026-08-30"))

        #expect(try store.currentRun() == pillars(pauses: [pause("2026-08-20", "2026-08-25")]))
        #expect(try pauses(in: folder).map { $0["updated_at"] as String } == ["2026-08-25T11:00:00.000Z"])
    }

    /// Review focus: a phone whose date went back (the date line, a clock set back). A pause never begins before
    /// its run's first day.
    @Test func aPauseNeverBeginsBeforeItsRunsFirstDay() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        try store.pauseRun(on: try day("2026-08-01"))

        #expect(try store.currentRun()?.pauses == [pause("2026-08-03")])
    }

    /// The same between a pause and its resume: he resumes, at the earliest, on the day he paused.
    @Test func aPauseIsNeverResumedBeforeItBegan() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))

        try store.resumeRun(on: try day("2026-08-18"))

        #expect(try store.currentRun()?.pauses == [pause("2026-08-20", "2026-08-20")])
    }

    /// And between a resume and the next pause: a run's pauses never overlap.
    @Test func aPauseNeverBeginsBeforeTheRunWasLastResumed() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-10"))
        try store.resumeRun(on: try day("2026-08-12"))
        try store.pauseRun(on: try day("2026-08-20"))
        try store.resumeRun(on: try day("2026-08-27"))

        try store.pauseRun(on: try day("2026-08-22"))

        #expect(try store.currentRun()?.pauses.last == pause("2026-08-27"))
    }

    /// End program on a paused run: the run ends, and its pause stays as it was. He paused, then ended; he never
    /// resumed. The next run starts with no pause, and can be paused in its turn.
    @Test func endingAPausedRunLeavesItsPauseNotResumed() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))

        try store.endRun(on: try day("2026-08-25"))

        #expect(try store.currentRun() == nil)
        #expect(try store.lastEndedRun().map { "\($0.programID) \($0.endedOn.iso)" } == "pillars 2026-08-25")
        #expect(try pauses(in: folder).map { $0["resumed_on"] as String? } == [nil])

        try store.startRun(of: "pillars", on: try day("2026-08-26"))
        #expect(try store.currentRun() == ProgramRun(programID: "pillars", startedOn: try day("2026-08-26")))
        try store.resumeRun(on: try day("2026-08-27"))
        #expect(try pauses(in: folder).map { $0["resumed_on"] as String? } == [nil])
        try store.pauseRun(on: try day("2026-08-28"))
        #expect(try store.currentRun()?.pauses == [pause("2026-08-28")])
    }

    /// A pause is of the run the app is on, and of no other: a run that ended without ever being paused gets none
    /// when the next one is paused, and with no run to pause after it nothing is written.
    @Test func pausingNeverReachesARunThatHasEnded() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.endRun(on: try day("2026-08-20"))

        try store.pauseRun(on: try day("2026-08-21"))
        #expect(try pauses(in: folder).isEmpty)

        try store.startRun(of: "summit", on: try day("2026-08-24"))
        try store.pauseRun(on: try day("2026-08-25"))

        let summit = try #require(try runs(in: folder).last)
        #expect(try pauses(in: folder).map { $0["run_id"] as String } == [summit["id"] as String])
        #expect(
            try store.currentRun()
                == ProgramRun(
                    programID: "summit", startedOn: try day("2026-08-24"), pauses: [pause("2026-08-25")]))
    }

    /// The same when it is the next program starting that ends it.
    @Test func startingAnotherProgramLeavesThePausedOnesPauseNotResumed() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))

        try store.startRun(of: "summit", on: try day("2026-08-25"))

        #expect(try store.currentRun() == ProgramRun(programID: "summit", startedOn: try day("2026-08-25")))
        #expect(try pauses(in: folder).map { $0["resumed_on"] as String? } == [nil])
    }

    /// The table's check is on the shape, for the days of a pause as for a run's.
    @Test(arguments: [("2026-13-45", nil), ("2026-08-20", "2026-13-45")] as [(String, String?)])
    func aDayOfAPauseThatIsNotADayIsReported(paused: String, resumed: String?) throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try insert([PauseRow(id: "a", paused: paused, resumed: resumed, made: "2026-08-20T14:03:27.123Z")], in: folder)

        #expect(throws: StoreError.notADay("2026-13-45")) { try store.currentRun() }
    }

    /// A pause as a row written straight into the file, of the one run it holds: what the store's own statements
    /// cannot be made to write (a chosen instant per row, a day no calendar has). `id` is one hex digit, repeated.
    private struct PauseRow {
        let id: Character
        let paused: String
        let resumed: String?
        let made: String
    }

    /// Writes the rows in the order given.
    private func insert(_ rows: [PauseRow], in folder: TemporaryFolder) throws {
        try DatabaseQueue(path: folder.database.path).write { database in
            for row in rows {
                let id = [8, 4, 4, 4, 12].map { String(repeating: row.id, count: $0) }.joined(separator: "-")
                try database.execute(
                    sql: """
                        INSERT INTO program_pause (id, run_id, paused_on, resumed_on, created_at, updated_at)
                        SELECT ?, id, ?, ?, ?, ? FROM program_run
                        """,
                    arguments: [id, row.paused, row.resumed, row.made, row.made]
                )
            }
        }
    }

    /// Every pause in the file, in the order the rows went in.
    private func pauses(in folder: TemporaryFolder) throws -> [Row] {
        try DatabaseQueue(path: folder.database.path).read { database in
            try Row.fetchAll(database, sql: "SELECT * FROM program_pause ORDER BY rowid")
        }
    }

    private func runs(in folder: TemporaryFolder) throws -> [Row] {
        try DatabaseQueue(path: folder.database.path).read { database in
            try Row.fetchAll(database, sql: "SELECT * FROM program_run ORDER BY rowid")
        }
    }

    /// The run every test starts, with `pauses`.
    private func pillars(pauses: [ProgramPause]) throws -> ProgramRun {
        ProgramRun(programID: "pillars", startedOn: try day("2026-08-03"), pauses: pauses)
    }

    private func pause(_ paused: String, _ resumed: String? = nil) throws -> ProgramPause {
        ProgramPause(pausedOn: try day(paused), resumedOn: try resumed.map(day))
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
