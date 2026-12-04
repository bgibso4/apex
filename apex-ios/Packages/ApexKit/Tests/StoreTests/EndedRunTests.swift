import Core
import Foundation
import GRDB
import Store
import Testing
import Training

/// How a run ends, and which run ended last: End program's write, and the read Home names what ended from.
struct EndedRunTests {
    /// End program: the run gets its last day, the row says it changed, and the app is on no program.
    @Test func endingTheRunLeavesNoneCurrent() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let clock = try Clock(["2026-08-03T09:00:00.000Z", "2026-08-20T10:00:00.000Z"])
        let store = try Store(.file(folder.database), now: clock.now)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        try store.endRun(on: try day("2026-08-20"))

        #expect(try store.currentRun() == nil)
        let row = try #require(try runs(in: folder).first)
        #expect((row["ended_on"] as String?) == "2026-08-20")
        #expect((row["created_at"] as String) == "2026-08-03T09:00:00.000Z")
        #expect((row["updated_at"] as String) == "2026-08-20T10:00:00.000Z")
    }

    @Test func theRunThatEndedLastIsRead() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.endRun(on: try day("2026-08-20"))

        #expect(try store.lastEndedRun().map { "\($0.programID) \($0.endedOn.iso)" } == "pillars 2026-08-20")
    }

    /// A program restarted the day it began: two runs started on one day are still two, by their stored ids.
    @Test func twoRunsStartedOnOneDayHaveTheirOwnIDs() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.endRun(on: try day("2026-08-20"))

        let ids = try store.endedRuns().map(\.id)

        #expect(ids.count == 2)
        #expect(Set(ids).count == 2)
    }

    /// Home draws the run that ended as it ran (This week, its card): the run comes whole, with its pauses and the
    /// days chosen for its week to open on, as `currentRun()` gives the run the app is on.
    @Test func theRunThatEndedLastComesWithItsPausesAndChosenWeekDays() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-02"))
        try store.pauseRun(on: try day("2026-08-05"))
        try store.resumeRun(on: try day("2026-08-12"))
        try store.chooseWeekStart(.wednesday, on: try day("2026-08-13"))
        let ran = try #require(try store.currentRun())

        try store.endRun(on: try day("2026-08-20"))

        #expect(try store.lastEndedRun()?.run == ran)
    }

    /// Its finished workouts come with it, oldest first: never another run's.
    @Test func theRunThatEndedLastComesWithItsFinishedWorkoutsAlone() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "summit", on: try day("2026-07-05"))
        try workout(week: 1, session: "lower-strength", on: "2026-07-06", in: store)
        try store.startRun(of: "pillars", on: try day("2026-08-02"))
        try workout(week: 1, session: "upper-strength-heavy-pull", on: "2026-08-04", in: store)
        try workout(week: 1, session: "lower-strength", on: "2026-08-03", in: store)

        try store.endRun(on: try day("2026-08-20"))

        let workouts = try #require(try store.lastEndedRun()).workouts
        #expect(workouts.map(\.place?.sessionID) == ["lower-strength", "upper-strength-heavy-pull"])
        #expect(workouts.allSatisfy { $0.finishedAt != nil })
    }

    /// A run knows which of its sessions are done, so a pause never moves one (issue 176): the run the app is on and
    /// the run that ended last alike, each with its own finished workouts, never one still open nor another run's.
    @Test func aRunComesWithTheSessionsItsFinishedWorkoutsDid() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "summit", on: try day("2026-07-05"))
        try workout(week: 1, session: "lower-strength", on: "2026-07-06", in: store)
        try store.startRun(of: "pillars", on: try day("2026-08-02"))
        try workout(week: 1, session: "upper-strength-heavy-pull", on: "2026-08-04", in: store)
        let open = try #require(ISO8601DateFormatter().date(from: "2026-08-05T17:30:00Z"))
        try store.startWorkout(week: 1, sessionID: "lower-strength", at: open, in: .gmt)

        #expect(
            try store.currentRun()?.done == [
                DoneSession(week: 1, sessionID: "upper-strength-heavy-pull", on: try day("2026-08-04"))
            ])
        #expect(
            try store.lastEndedRun()?.run.done == [
                DoneSession(week: 1, sessionID: "lower-strength", on: try day("2026-07-06"))
            ])
    }

    @Test func aNewStoreHasNoEndedRun() throws {
        #expect(try Store(.inMemory).lastEndedRun() == nil)
    }

    @Test func aRunTheAppIsOnHasNotEnded() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        #expect(try store.lastEndedRun() == nil)
    }

    /// Starting a program ends the one before it, and that one has ended as much as one ended by hand.
    @Test func aRunEndedByTheNextOneStartingIsTheOneThatEndedLast() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.startRun(of: "summit", on: try day("2026-08-20"))

        #expect(try store.lastEndedRun().map { "\($0.programID) \($0.endedOn.iso)" } == "pillars 2026-08-20")
    }

    /// The run that ended last is by the day it ended: not the first row in the file, and not the row made last.
    @Test func theRunThatEndedLastIsByItsLastDay() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try insert(
            [
                EndedRow(id: "a", program: "made-last", ended: "2026-08-20", made: "2026-09-30T09:00:00.000Z"),
                EndedRow(id: "b", program: "ended-last", ended: "2026-09-10", made: "2026-01-01T09:00:00.000Z"),
                EndedRow(id: "c", program: "ended-first", ended: "2026-08-01", made: "2026-05-01T09:00:00.000Z"),
            ], in: folder)

        #expect(try store.lastEndedRun()?.programID == "ended-last")
    }

    /// Two runs that ended on one day: the one made last, and of two made in one instant the greater id, so the
    /// answer is the same every time.
    @Test func ofRunsEndedOnOneDayItIsTheOneMadeLastThenTheGreaterId() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try insert(
            [
                EndedRow(id: "a", program: "lesser-id", ended: "2026-08-20", made: "2026-08-20T09:00:00.000Z"),
                EndedRow(id: "f", program: "made-first", ended: "2026-08-20", made: "2026-08-03T09:00:00.000Z"),
                EndedRow(id: "b", program: "greater-id", ended: "2026-08-20", made: "2026-08-20T09:00:00.000Z"),
            ], in: folder)

        #expect(try store.lastEndedRun()?.programID == "greater-id")
    }

    /// A phone whose date went back (the date line, a clock set back) since the run began: the run's last day is
    /// never before its first. It trained, so it ran.
    @Test func aRunNeverEndsBeforeItsFirstDay() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try workout(week: 1, session: "lower-strength", on: "2026-08-03", in: store)

        try store.endRun(on: try day("2026-08-02"))

        #expect(try store.lastEndedRun().map { "\($0.programID) \($0.endedOn.iso)" } == "pillars 2026-08-03")
    }

    /// The same when it is the next program starting that ends it.
    @Test func aRunEndedByTheNextOneNeverEndsBeforeItsFirstDay() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try workout(week: 1, session: "lower-strength", on: "2026-08-03", in: store)

        try store.startRun(of: "summit", on: try day("2026-08-02"))

        #expect(try store.lastEndedRun().map { "\($0.programID) \($0.endedOn.iso)" } == "pillars 2026-08-03")
        #expect(try store.currentRun() == ProgramRun(programID: "summit", startedOn: try day("2026-08-02")))
    }

    /// Ben, 2026-12-03 (decisions page, card 1): a run scheduled ahead and ended before it begins is never run. With
    /// no workout of its own it is removed, its pauses and chosen week days with it, so the run that ended before
    /// it is still the last.
    @Test func aRunEndedBeforeItBeginsIsNeverRun() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.startRun(of: "summit", on: try day("2026-07-05"))
        try store.endRun(on: try day("2026-07-30"))
        try store.startRun(of: "pillars", on: try day("2026-08-10"))
        try store.chooseWeekStart(.wednesday, on: try day("2026-08-10"))
        try store.pauseRun(on: try day("2026-08-10"))

        try store.endRun(on: try day("2026-08-07"))

        #expect(try store.lastEndedRun().map { "\($0.programID) \($0.endedOn.iso)" } == "summit 2026-07-30")
        #expect(try store.currentRun() == nil)
        #expect(try runs(in: folder).map { $0["program_id"] as String } == ["summit"])
    }

    /// The same when it is the next program starting, before the first one's day, that ends it.
    @Test func aRunTheNextOneReplacesBeforeItBeginsIsNeverRun() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-10"))

        try store.startRun(of: "summit", on: try day("2026-08-07"))

        #expect(try store.lastEndedRun() == nil)
        #expect(try store.currentRun() == ProgramRun(programID: "summit", startedOn: try day("2026-08-07")))
    }

    /// A run started and ended on one day ran that day.
    @Test func aRunCanEndTheDayItStarted() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        try store.endRun(on: try day("2026-08-03"))

        #expect(try store.lastEndedRun().map { "\($0.programID) \($0.endedOn.iso)" } == "pillars 2026-08-03")
    }

    /// Asked twice, or with no program active: nothing to end, and the run that ended keeps its day.
    @Test func endingWithNoRunChangesNothing() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        // One instant for each of the four calls, the two that end nothing included.
        let clock = try Clock([
            "2026-08-01T09:00:00.000Z", "2026-08-03T09:00:00.000Z", "2026-08-20T10:00:00.000Z",
            "2026-08-25T10:00:00.000Z",
        ])
        let store = try Store(.file(folder.database), now: clock.now)
        try store.endRun(on: try day("2026-08-01"))
        #expect(try runs(in: folder).isEmpty)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.endRun(on: try day("2026-08-20"))

        try store.endRun(on: try day("2026-08-25"))

        let rows = try runs(in: folder)
        #expect(rows.map { $0["ended_on"] as String? } == ["2026-08-20"])
        #expect(rows.map { $0["updated_at"] as String } == ["2026-08-20T10:00:00.000Z"])
    }

    /// Ending is final, and the program can be picked again: a new run, from its first week.
    @Test func aProgramCanBeStartedAgainAfterItEnded() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.endRun(on: try day("2026-08-20"))

        try store.startRun(of: "pillars", on: try day("2026-08-24"))

        #expect(try store.currentRun() == ProgramRun(programID: "pillars", startedOn: try day("2026-08-24")))
        #expect(try store.lastEndedRun().map { "\($0.programID) \($0.endedOn.iso)" } == "pillars 2026-08-20")
    }

    /// The table's check is on the shape, for the day a run ended as for the day it started.
    @Test func anEndedDayThatIsNotADayIsReported() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try insert(
            [EndedRow(id: "a", program: "pillars", ended: "2026-13-45", made: "2026-08-20T14:03:27.123Z")], in: folder)

        #expect(throws: StoreError.notADay("2026-13-45")) { try store.lastEndedRun() }
    }

    // MARK: - Every ended run (Past programs, issue 285)

    @Test func noRunEndedIsNone() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        #expect(try store.endedRuns().isEmpty)
    }

    /// The run ended last first, in the order `lastEndedRun` picks from: by the day it ended, then the one made
    /// last, then the greater id. The run the app is on is not one.
    @Test func everyEndedRunComesInTheOrderTheLastIsPickedBy() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try insert(
            [
                EndedRow(id: "a", program: "lesser-id", ended: "2026-08-20", made: "2026-08-20T09:00:00.000Z"),
                EndedRow(id: "c", program: "ended-first", ended: "2026-03-01", made: "2026-09-30T09:00:00.000Z"),
                EndedRow(id: "f", program: "made-first", ended: "2026-08-20", made: "2026-08-03T09:00:00.000Z"),
                EndedRow(id: "b", program: "greater-id", ended: "2026-08-20", made: "2026-08-20T09:00:00.000Z"),
                EndedRow(id: "d", program: "ended-last", ended: "2026-09-10", made: "2026-01-01T09:00:00.000Z"),
            ], in: folder)
        try store.startRun(of: "pillars", on: try day("2026-10-04"))

        let ended = try store.endedRuns()

        #expect(ended.map(\.programID) == ["ended-last", "greater-id", "lesser-id", "made-first", "ended-first"])
        #expect(try store.lastEndedRun() == ended.first)
    }

    /// Each run comes whole, with its own finished workouts: never another run's.
    @Test func eachEndedRunComesWithItsOwnWorkouts() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "summit", on: try day("2026-07-05"))
        try workout(week: 1, session: "lower-strength", on: "2026-07-06", in: store)
        try store.startRun(of: "pillars", on: try day("2026-08-02"))
        try workout(week: 1, session: "upper-strength-heavy-pull", on: "2026-08-04", in: store)
        try workout(week: 1, session: "lower-strength", on: "2026-08-05", in: store)
        try store.endRun(on: try day("2026-08-20"))

        let ended = try store.endedRuns()

        #expect(ended.map(\.programID) == ["pillars", "summit"])
        #expect(
            ended.map { $0.workouts.map(\.place?.sessionID) } == [
                ["upper-strength-heavy-pull", "lower-strength"], ["lower-strength"],
            ])
    }

    /// A run that has ended, as a row written straight into the file: what the store's own statements cannot be
    /// made to write (a chosen instant per row, a day no calendar has). `id` is one hex digit, repeated.
    private struct EndedRow {
        let id: Character
        let program: String
        let ended: String
        let made: String
    }

    /// Writes the rows in the order given, each begun on 2026-01-01.
    private func insert(_ rows: [EndedRow], in folder: TemporaryFolder) throws {
        try DatabaseQueue(path: folder.database.path).write { database in
            for row in rows {
                let id = [8, 4, 4, 4, 12].map { String(repeating: row.id, count: $0) }.joined(separator: "-")
                try database.execute(
                    sql: """
                        INSERT INTO program_run (id, program_id, started_on, ended_on, created_at, updated_at)
                        VALUES (?, ?, '2026-01-01', ?, ?, ?)
                        """,
                    arguments: [id, row.program, row.ended, row.made, row.made]
                )
            }
        }
    }

    /// Every run in the file, in the order they were made.
    private func runs(in folder: TemporaryFolder) throws -> [Row] {
        try DatabaseQueue(path: folder.database.path).read { database in
            try Row.fetchAll(database, sql: "SELECT * FROM program_run ORDER BY created_at, rowid")
        }
    }

    /// Starts and finishes a workout of the run the app is on, at 5:30 pm UTC on `iso`.
    private func workout(week: Int, session: String, on iso: String, in store: Store) throws {
        let moment = try #require(ISO8601DateFormatter().date(from: "\(iso)T17:30:00Z"))
        try store.startWorkout(week: week, sessionID: session, at: moment, in: .gmt)
        try store.finishWorkout(at: moment.addingTimeInterval(3_600))
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
