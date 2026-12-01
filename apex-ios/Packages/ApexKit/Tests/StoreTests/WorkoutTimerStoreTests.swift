import Core
import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// The timed set running (`v8`): started with ▶, read back with the workout, so a kill finds it; gone once its set
/// is logged, and with the workout when it is finished, discarded or deleted.
struct WorkoutTimerStoreTests {
    private static let honolulu = TimeZone(identifier: "Pacific/Honolulu") ?? .gmt
    private static let started = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z

    private static func moment(_ seconds: Double) -> Date { started.addingTimeInterval(seconds) }

    /// A store on a run of Pillars that started on 2026-08-16, with session "upper" of week 1 in progress.
    private func started() throws -> Store {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.honolulu)
        return store
    }

    private func timerCount(_ store: Store) throws -> Int? {
        try store.queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout_timer") }
    }

    @Test func aStartedSetIsReadBackWithTheWorkout() throws {
        let store = try started()
        try store.startTimer(exerciseID: "plank", number: 2, at: Self.moment(90), in: Self.honolulu)

        #expect(
            try store.openWorkout()?.timer
                == WorkoutTimer(exerciseID: "plank", number: 2, startedAt: Self.moment(90)))
        let zone = try store.queue.read { try String.fetchOne($0, sql: "SELECT started_zone FROM workout_timer") }
        #expect(zone == "Pacific/Honolulu")
    }

    @Test func noTimerRunsAtFirst() throws {
        #expect(try started().openWorkout()?.timer == nil)
    }

    /// One set runs at a time: a second start is refused, and the first runs on.
    @Test func aSecondStartIsRefused() throws {
        let store = try started()
        try store.startTimer(exerciseID: "plank", number: 1, at: Self.moment(10), in: Self.honolulu)

        #expect(throws: (any Error).self) {
            try store.startTimer(exerciseID: "plank", number: 2, at: Self.moment(20), in: Self.honolulu)
        }
        #expect(try store.openWorkout()?.timer?.number == 1)
    }

    /// With no workout in progress nothing starts, and it says so.
    @Test func aStartWithNoWorkoutThrows() throws {
        let store = try Store(.inMemory)
        #expect(throws: StoreError.self) {
            try store.startTimer(exerciseID: "plank", number: 1, at: Self.moment(10), in: Self.honolulu)
        }
    }

    /// Logging its set stops it, in the same write; logging another set leaves it running.
    @Test func loggingItsSetStopsIt() throws {
        let store = try started()
        try store.startTimer(exerciseID: "plank", number: 1, at: Self.moment(10), in: Self.honolulu)
        try store.logSet(
            exerciseID: "row", number: 1, values: SetValues(reps: 8), at: Self.moment(30), in: Self.honolulu)
        #expect(try store.openWorkout()?.timer != nil)

        try store.logSet(
            exerciseID: "plank", number: 1, values: SetValues(seconds: 45), at: Self.moment(55), in: Self.honolulu)
        let record = try #require(try store.openWorkout())
        #expect(record.timer == nil)
        #expect(record.sets.first { $0.exerciseID == "plank" }?.values.seconds == 45)
    }

    @Test func finishingRemovesIt() throws {
        let store = try started()
        try store.startTimer(exerciseID: "plank", number: 1, at: Self.moment(10), in: Self.honolulu)
        try store.finishWorkout(at: Self.moment(20))

        #expect(try timerCount(store) == 0)
    }

    @Test func discardingRemovesIt() throws {
        let store = try started()
        try store.startTimer(exerciseID: "plank", number: 1, at: Self.moment(10), in: Self.honolulu)
        try store.discardWorkout()

        #expect(try timerCount(store) == 0)
        #expect(try store.queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout") } == 0)
    }

    /// Ending the run finishes its workout as it is, and the timer goes with it.
    @Test func endingTheRunRemovesIt() throws {
        let store = try started()
        try store.startTimer(exerciseID: "plank", number: 1, at: Self.moment(10), in: Self.honolulu)
        try store.endRun(on: try #require(Day(iso: "2026-08-20")))

        #expect(try timerCount(store) == 0)
    }

    /// A finished workout left with a timer by a writer before this one (a restore) still deletes whole.
    @Test func deletingAFinishedWorkoutRemovesWhatItHolds() throws {
        let store = try started()
        try store.finishWorkout(at: Self.moment(20))
        try store.queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO workout_timer (id, workout_id, exercise_id, set_number, started_at, started_zone,
                        created_at, updated_at)
                    SELECT '00000000-0000-4000-8000-000000000009', id, 'plank', 1, started_at, 'UTC', started_at,
                        started_at FROM workout
                    """)
        }
        try store.deleteWorkout(week: 1, sessionID: "upper")

        #expect(try timerCount(store) == 0)
    }
}
