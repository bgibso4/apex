import Core
import Foundation
import Testing
import Training

@testable import Store

/// Session detail's storage (`SessionDetailStorage`): one finished workout by its id, of any run, and its delete.
struct SessionDetailStoreTests {
    private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt
    private static let first = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z

    private static func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }
    private static func moment(days: Int, minutes: Double = 0) -> Date {
        first.addingTimeInterval(Double(days) * 86_400 + minutes * 60)
    }

    /// Does session `session` of week `week` on `days` after the first, logging one set of the squat at `pounds`
    /// for 5, and returns its id.
    @discardableResult
    private func workout(
        _ store: Store, week: Int = 1, _ session: String, days: Int, pounds: Double = 225, finished: Bool = true
    ) throws -> UUID {
        try store.startWorkout(week: week, sessionID: session, at: Self.moment(days: days), in: Self.zone)
        try store.logSet(
            exerciseID: "back-squat",
            number: 1,
            values: SetValues(pounds: pounds, reps: 5),
            at: Self.moment(days: days, minutes: 10),
            in: Self.zone
        )
        let id = try #require(try store.openWorkout()?.id)
        if finished { try store.finishWorkout(at: Self.moment(days: days, minutes: 60)) }
        return id
    }

    @Test func aFinishedWorkoutReadsBackWithAllItHoldsAndItsRun() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: Self.day("2026-08-16"))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.moment(days: 0), in: Self.zone)
        try store.tick(ProtocolTick(.warmUp, "Hip Mobility Flow"), at: Self.moment(days: 0, minutes: 2), in: Self.zone)
        try store.logSet(
            exerciseID: "back-squat",
            number: 1,
            values: SetValues(pounds: 225, reps: 5),
            at: Self.moment(days: 0, minutes: 10),
            in: Self.zone
        )
        try store.rate(exerciseID: "back-squat", rpe: 8)
        let id = try #require(try store.openWorkout()?.id)
        try store.finishWorkout(at: Self.moment(days: 0, minutes: 60))

        let found = try #require(try store.finishedWorkout(id))

        #expect(found.id == id)
        #expect(found.record.id == id)
        #expect(found.run.programID == "pillars")
        #expect(found.run.startedOn == (try Self.day("2026-08-16")))
        #expect(found.record.sessionID == "upper")
        #expect(found.record.zone == Self.zone)
        #expect(found.record.finishedAt == Self.moment(days: 0, minutes: 60))
        #expect(found.record.sets.map(\.values) == [SetValues(pounds: 225, reps: 5)])
        #expect(found.record.ratings == ["back-squat": 8])
        #expect(found.record.ticked == [ProtocolTick(.warmUp, "Hip Mobility Flow")])
    }

    /// History opens a workout of an ended run: it is read by its id, never by the run the app is on.
    @Test func aWorkoutOfAnEndedRunReadsBack() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "foundations", on: Self.day("2026-08-16"))
        let id = try workout(store, "a", days: 0)
        try store.startRun(of: "pillars", on: Self.day("2026-08-23"))

        let found = try #require(try store.finishedWorkout(id))

        #expect(found.run.programID == "foundations")
        #expect(found.record.sessionID == "a")
    }

    @Test func anUnknownIdAndAWorkoutInProgressReadNothing() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: Self.day("2026-08-16"))
        let open = try workout(store, "upper", days: 0, finished: false)

        #expect(try store.finishedWorkout(open) == nil)
        #expect(try store.finishedWorkout(UUID()) == nil)
    }

    /// Its PRs are judged against what came before it, of any run: a heavier set a day later is not in its
    /// history, nor is its own.
    @Test func itsHistoriesHoldOnlyWorkoutsThatStartedBeforeIt() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "foundations", on: Self.day("2026-08-16"))
        try workout(store, "a", days: 0, pounds: 200)
        try store.startRun(of: "pillars", on: Self.day("2026-08-16"))
        let id = try workout(store, "b", days: 1, pounds: 225)
        try workout(store, "c", days: 2, pounds: 250)

        let found = try #require(try store.finishedWorkout(id))

        #expect(found.histories["back-squat"]?.heaviest == [5: 200])
    }

    @Test func theFirstWorkoutHasNoHistory() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: Self.day("2026-08-16"))
        let id = try workout(store, "a", days: 0)

        #expect(try store.finishedWorkout(id)?.histories.isEmpty == true)
    }

    @Test func deleteRemovesTheWorkoutAndAllItHoldsAndLeavesTheOthers() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "foundations", on: Self.day("2026-08-16"))
        let gone = try workout(store, "a", days: 0)
        try store.startRun(of: "pillars", on: Self.day("2026-08-23"))
        let kept = try workout(store, "b", days: 1)

        try store.deleteWorkout(gone)

        #expect(try store.finishedWorkout(gone) == nil)
        #expect(try store.finishedWorkout(kept) != nil)
        try store.queue.read { database in
            for table in ["workout_set", "workout_protocol", "workout_exercise", "workout_progression"] {
                let left = try Int.fetchOne(
                    database, sql: "SELECT COUNT(*) FROM \(table) WHERE workout_id = ?", arguments: [Stored.id(gone)])
                #expect(left == 0, "\(table)")
            }
        }
    }

    @Test func deleteLeavesAWorkoutInProgressAndAnUnknownIdChangesNothing() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: Self.day("2026-08-16"))
        let open = try workout(store, "upper", days: 0, finished: false)

        try store.deleteWorkout(open)
        try store.deleteWorkout(UUID())

        #expect(try store.openWorkout()?.id == open)
    }

    @Test func historyCarriesEachWorkoutsId() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: Self.day("2026-08-16"))
        let id = try workout(store, "a", days: 0)

        #expect(try store.history().flatMap(\.workouts).map(\.id) == [id])
    }
}
