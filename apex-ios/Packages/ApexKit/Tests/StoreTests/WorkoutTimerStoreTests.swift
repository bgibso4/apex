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

    /// A plank set of 45 s: the numbers ▶ keeps with its timer.
    private static let plank = SetValues(seconds: 45)

    private static func moment(_ seconds: Double) -> Date { started.addingTimeInterval(seconds) }

    /// A store on a run of Pillars that started on 2026-08-16, with session "upper" of week 1 in progress.
    private func started() throws -> Store {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.honolulu)
        return store
    }

    private struct Logged: Equatable {
        let seconds: Int?
        let moment: String?
        let zone: String?
    }

    /// The sets logged in any workout: their seconds, moment and zone.
    private func logged(_ store: Store) throws -> [Logged] {
        try store.queue.read { database in
            try Row.fetchAll(
                database, sql: "SELECT seconds, logged_at, logged_zone FROM workout_set WHERE logged_at IS NOT NULL"
            ).map { Logged(seconds: $0["seconds"], moment: $0["logged_at"], zone: $0["logged_zone"]) }
        }
    }

    private func timerCount(_ store: Store) throws -> Int? {
        try store.queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout_timer") }
    }

    @Test func aStartedSetIsReadBackWithTheWorkout() throws {
        let store = try started()
        try store.startTimer(exerciseID: "plank", number: 2, values: Self.plank, at: Self.moment(90), in: Self.honolulu)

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
        try store.startTimer(exerciseID: "plank", number: 1, values: Self.plank, at: Self.moment(10), in: Self.honolulu)

        #expect(throws: (any Error).self) {
            try store.startTimer(
                exerciseID: "plank", number: 2, values: Self.plank, at: Self.moment(20), in: Self.honolulu)
        }
        #expect(try store.openWorkout()?.timer?.number == 1)
    }

    /// With no workout in progress nothing starts, and it says so.
    @Test func aStartWithNoWorkoutThrows() throws {
        let store = try Store(.inMemory)
        #expect(throws: StoreError.self) {
            try store.startTimer(
                exerciseID: "plank", number: 1, values: Self.plank, at: Self.moment(10), in: Self.honolulu)
        }
    }

    /// Logging its set stops it, in the same write; logging another set leaves it running.
    @Test func loggingItsSetStopsIt() throws {
        let store = try started()
        try store.startTimer(exerciseID: "plank", number: 1, values: Self.plank, at: Self.moment(10), in: Self.honolulu)
        try store.logSet(
            exerciseID: "row", number: 1, values: SetValues(reps: 8), at: Self.moment(30), in: Self.honolulu)
        #expect(try store.openWorkout()?.timer != nil)

        try store.logSet(
            exerciseID: "plank", number: 1, values: SetValues(seconds: 45), at: Self.moment(55), in: Self.honolulu)
        let record = try #require(try store.openWorkout())
        #expect(record.timer == nil)
        #expect(record.sets.first { $0.exerciseID == "plank" }?.values.seconds == 45)
    }

    /// ▶ keeps the set's numbers with its timer, not logged: the store can then log it if the workout ends first.
    @Test func aStartKeepsTheSetsNumbers() throws {
        let store = try started()
        try store.startTimer(exerciseID: "plank", number: 1, values: Self.plank, at: Self.moment(10), in: Self.honolulu)

        let set = try #require(try store.openWorkout()?.sets.first { $0.exerciseID == "plank" })
        #expect(set.values == Self.plank)
        #expect(!set.isLogged)
    }

    /// Issue 152, item 17 (Ben: "a half-done set should be saved"): Finish while a set runs logs the whole seconds
    /// done, at the moment of Finish, and the timer goes.
    @Test func finishingLogsTheSecondsDone() throws {
        let store = try started()
        try store.startTimer(exerciseID: "plank", number: 1, values: Self.plank, at: Self.moment(10), in: Self.honolulu)
        try store.finishWorkout(at: Self.moment(30.6))

        #expect(try timerCount(store) == 0)
        #expect(
            try logged(store) == [Logged(seconds: 20, moment: "2026-08-20T14:00:30.600Z", zone: "Pacific/Honolulu")])
    }

    /// At least 1 s, as ■ logs (`LiveWorkout.Running.secondsDone`); never more than the set time, at the moment it
    /// ran out.
    @Test(arguments: [(10.5, 1, "2026-08-20T14:00:10.500Z"), (600, 45, "2026-08-20T14:00:55.000Z")])
    func aSetJustStartedOrRunOutLogsItsBounds(finishedAfter: Double, seconds: Int, loggedAt: String) throws {
        let store = try started()
        try store.startTimer(exerciseID: "plank", number: 1, values: Self.plank, at: Self.moment(10), in: Self.honolulu)
        try store.finishWorkout(at: Self.moment(finishedAfter))

        #expect(try logged(store) == [Logged(seconds: seconds, moment: loggedAt, zone: "Pacific/Honolulu")])
    }

    @Test func discardingRemovesIt() throws {
        let store = try started()
        try store.startTimer(exerciseID: "plank", number: 1, values: Self.plank, at: Self.moment(10), in: Self.honolulu)
        try store.discardWorkout()

        #expect(try timerCount(store) == 0)
        #expect(try store.queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout") } == 0)
    }

    /// Ending the run finishes its workout as it is, with the set running logged as at Finish, at the store's clock;
    /// the workout then ends at that set.
    @Test func endingTheRunLogsTheSetRunning() throws {
        let store = try Store(.inMemory, now: { Self.moment(25) })
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.honolulu)
        try store.startTimer(exerciseID: "plank", number: 1, values: Self.plank, at: Self.moment(10), in: Self.honolulu)
        try store.endRun(on: try #require(Day(iso: "2026-08-20")))

        #expect(try timerCount(store) == 0)
        #expect(
            try logged(store) == [Logged(seconds: 15, moment: "2026-08-20T14:00:25.000Z", zone: "Pacific/Honolulu")])
        let finished = try store.queue.read { try String.fetchOne($0, sql: "SELECT finished_at FROM workout") }
        #expect(finished == "2026-08-20T14:00:25.000Z")
    }

    /// The set logged by Finish is the exercise's start, as one ticked: a reason it was given to be skipped, and
    /// its answer, go in the same write (the review of #179).
    @Test func theSetLoggedByFinishTakesTheExercisesReasonAndAnswerAway() throws {
        let store = try started()
        try store.skip(["plank"], because: .ranOutOfTime)
        try store.answer(
            exerciseID: "plank", ProgressionAnswer(Progression(direction: .stepUp, pounds: 170), taken: true))
        try store.startTimer(exerciseID: "plank", number: 1, values: Self.plank, at: Self.moment(10), in: Self.honolulu)
        try store.finishWorkout(at: Self.moment(30))

        let reasons = try store.queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout_skip_reason") }
        let answers = try store.queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout_progression") }
        #expect(reasons == 0)
        #expect(answers == 0)
    }

    /// The row's change is dated by the store's clock, as every change is; the set by when it ran out.
    @Test func theSetLoggedByFinishIsChangedAtTheStoresClock() throws {
        let clock = SetClock(Self.started)
        let store = try Store(.inMemory, now: clock.now)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.honolulu)
        try store.startTimer(exerciseID: "plank", number: 1, values: Self.plank, at: Self.moment(10), in: Self.honolulu)
        clock.set(Self.moment(3600))
        try store.finishWorkout(at: Self.moment(3600))

        let changed = try store.queue.read { try String.fetchOne($0, sql: "SELECT updated_at FROM workout_set") }
        #expect(changed == "2026-08-20T15:00:00.000Z")
        #expect(try logged(store).first?.moment == "2026-08-20T14:00:55.000Z")
    }

    /// A finish at a moment before ▶ (Finish as it is ends at the last set logged) never ends before the set it
    /// logs (the review of #179).
    @Test func aFinishNeverEndsBeforeTheSetItLogs() throws {
        let store = try started()
        try store.startTimer(exerciseID: "plank", number: 1, values: Self.plank, at: Self.moment(10), in: Self.honolulu)
        try store.finishWorkout(at: Self.moment(5))

        let finished = try store.queue.read { try String.fetchOne($0, sql: "SELECT finished_at FROM workout") }
        #expect(try logged(store).first?.moment == "2026-08-20T14:00:10.000Z")
        #expect(finished == "2026-08-20T14:00:10.000Z")
    }

    /// A timer from before ▶ kept its set's numbers has no set time to count against: it goes, logging nothing.
    @Test func aTimerWithoutItsNumbersLogsNothing() throws {
        let store = try started()
        try store.queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO workout_timer (id, workout_id, exercise_id, set_number, started_at, started_zone,
                        created_at, updated_at)
                    SELECT '00000000-0000-4000-8000-000000000009', id, 'plank', 1, started_at, 'UTC', started_at,
                        started_at FROM workout
                    """)
        }
        try store.finishWorkout(at: Self.moment(30))

        #expect(try timerCount(store) == 0)
        #expect(try logged(store).isEmpty)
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
