import Core
import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// The store's statements over `logged_run` (`RunLogStorage`): a run kept and read back whole, changed in place, and
/// the order the Run tab lists them in.
struct LoggedRunStoreTests {
    private static func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    /// A run with everything given.
    private static func run() throws -> LoggedRun {
        LoggedRun(
            day: try day("2026-08-18"),
            meters: 5_471.77,
            seconds: 1_920,
            place: .treadmill,
            hasIntervals: true,
            painDuring: 2,
            painAfter: 3,
            rpe: 7,
            note: "Felt good. New shoes."
        )
    }

    @Test func noRunIsLoggedAtFirst() throws {
        #expect(try Store(.inMemory).loggedRuns().isEmpty)
    }

    @Test func aRunIsReadBackAsItWasKept() throws {
        let store = try Store(.inMemory)
        let run = try Self.run()
        try store.saveRun(run)

        #expect(try store.loggedRuns() == [run])
    }

    @Test func aRunWithNothingButItsDistanceAndTimeIsReadBackSo() throws {
        let store = try Store(.inMemory)
        let bare = LoggedRun(day: try Self.day("2026-08-18"), meters: 1_000, seconds: 300, place: .outside)
        try store.saveRun(bare)

        #expect(try store.loggedRuns() == [bare])
    }

    @Test func aRunKeptAgainIsChangedInPlace() throws {
        let clock = try Clock(["2026-08-20T14:03:27.123Z", "2026-08-21T09:00:00.000Z"])
        let store = try Store(.inMemory, now: clock.now)
        var run = try Self.run()
        try store.saveRun(run)
        run.meters = 6_000
        run.painAfter = nil
        run.note = nil
        try store.saveRun(run)

        #expect(try store.loggedRuns() == [run])
        let times = try store.queue.read { database in
            try Row.fetchOne(database, sql: "SELECT created_at, updated_at FROM logged_run")
        }
        #expect(times?["created_at"] == "2026-08-20T14:03:27.123Z")
        #expect(times?["updated_at"] == "2026-08-21T09:00:00.000Z")
    }

    @Test func aRunChangedWithTheClockSetBackIsNeverChangedBeforeItWasLogged() throws {
        let clock = try Clock(["2026-08-21T09:00:00.000Z", "2026-08-20T14:03:27.123Z"])
        let store = try Store(.inMemory, now: clock.now)
        var run = try Self.run()
        try store.saveRun(run)
        run.seconds = 2_000
        try store.saveRun(run)

        #expect(try store.loggedRuns() == [run])
        let times = try store.queue.read { database in
            try Row.fetchOne(database, sql: "SELECT created_at, updated_at FROM logged_run")
        }
        #expect(times?["created_at"] == "2026-08-21T09:00:00.000Z")
        #expect(times?["updated_at"] == "2026-08-21T09:00:00.000Z")
    }

    @Test func aRunTheTableRefusesIsNotKept() throws {
        let store = try Store(.inMemory)
        var bad = try Self.run()
        bad.painDuring = 11

        #expect(throws: DatabaseError.self) { try store.saveRun(bad) }
        #expect(try store.loggedRuns().isEmpty)
    }

    @Test func aDeletedRunIsGoneAndTheOthersAreKept() throws {
        let store = try Store(.inMemory)
        let kept = LoggedRun(day: try Self.day("2026-08-15"), meters: 1_000, seconds: 300)
        let deleted = try Self.run()
        try store.saveRun(kept)
        try store.saveRun(deleted)

        try store.deleteRun(deleted.id)

        #expect(try store.loggedRuns() == [kept])
    }

    @Test func deletingARunNotKeptChangesNothing() throws {
        let store = try Store(.inMemory)
        let kept = try Self.run()
        try store.saveRun(kept)

        try store.deleteRun(UUID())

        #expect(try store.loggedRuns() == [kept])
    }

    /// Newest first by the day run, then by when it was logged, then by id: never by the order rows went in.
    @Test func runsAreNewestFirstByDayThenByWhenLogged() throws {
        let clock = try Clock([
            "2026-08-20T10:00:00.000Z", "2026-08-20T09:00:00.000Z", "2026-08-20T11:00:00.000Z",
        ])
        let store = try Store(.inMemory, now: clock.now)
        let older = LoggedRun(day: try Self.day("2026-08-15"), meters: 1_000, seconds: 300)
        let laterLogged = LoggedRun(day: try Self.day("2026-08-18"), meters: 2_000, seconds: 600)
        let earlierLogged = LoggedRun(day: try Self.day("2026-08-18"), meters: 3_000, seconds: 900)
        try store.saveRun(laterLogged)
        try store.saveRun(earlierLogged)
        try store.saveRun(older)

        #expect(try store.loggedRuns() == [laterLogged, earlierLogged, older])
    }
}
