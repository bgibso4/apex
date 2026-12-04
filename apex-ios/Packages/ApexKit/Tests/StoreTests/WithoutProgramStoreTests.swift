import Core
import Foundation
import Testing
import Training

@testable import Store

/// A workout without a program in the store (plan 2026-12-04-workout-without-a-program): started with or without a
/// run, read back open and finished, kept apart in History's read, and left alone by a run's end.
struct WithoutProgramStoreTests {
    private static let zone = TimeZone(identifier: "Pacific/Honolulu") ?? .gmt
    private static let start = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z

    private static func moment(_ minutes: Double) -> Date { start.addingTimeInterval(minutes * 60) }

    private static func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    private static func log(_ store: Store, _ exercise: String, _ number: Int, _ values: SetValues, at moment: Date)
        throws
    {
        try store.logSet(exerciseID: exercise, number: number, values: values, at: moment, in: zone)
    }

    @Test func oneStartsWithNoRun() throws {
        let store = try Store(.inMemory)

        try store.startWorkoutWithoutProgram(at: Self.start, in: Self.zone)

        let open = try #require(try store.openWorkout())
        #expect(open.place == nil)
        #expect(open.startedAt == Self.start && open.zone == Self.zone)
    }

    @Test func oneStartsBesideARun() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try Self.day("2026-08-16"))

        try store.startWorkoutWithoutProgram(at: Self.start, in: Self.zone)

        #expect(try store.openWorkout()?.place == nil)
    }

    @Test func noneStartsWhileAWorkoutIsOpen() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try Self.day("2026-08-16"))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.start, in: Self.zone)

        #expect(throws: StoreError.notStarted) {
            try store.startWorkoutWithoutProgram(at: Self.moment(1), in: Self.zone)
        }
    }

    @Test func oneIsOpenAtATime() throws {
        let store = try Store(.inMemory)
        try store.startWorkoutWithoutProgram(at: Self.start, in: Self.zone)

        #expect(throws: StoreError.notStarted) {
            try store.startWorkoutWithoutProgram(at: Self.moment(1), in: Self.zone)
        }
    }

    @Test func aRunsSessionWaitsForIt() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try Self.day("2026-08-16"))
        try store.startWorkoutWithoutProgram(at: Self.start, in: Self.zone)

        #expect(throws: StoreError.notStarted) {
            try store.startWorkout(week: 1, sessionID: "upper", at: Self.moment(1), in: Self.zone)
        }
    }

    /// Ending the program leaves it open, its set running still running: it is of no run.
    @Test func endingTheRunLeavesItAsItIs() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try Self.day("2026-08-16"))
        try store.startWorkoutWithoutProgram(at: Self.start, in: Self.zone)
        try store.startTimer(
            exerciseID: "plank", number: 1, values: SetValues(seconds: 60), at: Self.moment(1), in: Self.zone)

        try store.endRun(on: try Self.day("2026-08-20"))

        let open = try #require(try store.openWorkout())
        #expect(open.place == nil)
        #expect(open.timer?.exerciseID == "plank")
        #expect(open.sets.allSatisfy { !$0.isLogged })
    }

    /// Finished, it is in History's read apart from the runs, and a run's workouts hold none of it.
    @Test func historyKeepsItApart() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try Self.day("2026-08-16"))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.start, in: Self.zone)
        try store.finishWorkout(at: Self.moment(60))
        try store.startWorkoutWithoutProgram(at: Self.moment(120), in: Self.zone)
        try Self.log(store, "back-squat", 1, SetValues(pounds: 225, reps: 5, kilograms: 102), at: Self.moment(125))
        try store.finishWorkout(at: Self.moment(180))

        let history = try store.history()

        #expect(history.runs.flatMap(\.workouts).map(\.place?.sessionID) == ["upper"])
        let without = try #require(history.withoutProgram.first)
        #expect(history.withoutProgram.count == 1)
        #expect(without.place == nil && without.finishedAt == Self.moment(180))
        #expect(without.sets.map(\.values) == [SetValues(pounds: 225, reps: 5, kilograms: 102)])
    }

    /// Session detail reads it with no run, and what it holds.
    @Test func itIsReadWithNoRun() throws {
        let store = try Store(.inMemory)
        try store.startWorkoutWithoutProgram(at: Self.start, in: Self.zone)
        try Self.log(store, "back-squat", 1, SetValues(pounds: 225, reps: 5), at: Self.moment(5))
        let id = try #require(try store.openWorkout()?.id)
        try store.finishWorkout(at: Self.moment(60))

        let found = try #require(try store.finishedWorkout(id))

        #expect(found.run == nil)
        #expect(found.record.place == nil)
        #expect(found.record.sets.map(\.values) == [SetValues(pounds: 225, reps: 5)])
    }

    /// The next workout of any kind starts from it: its sets are last time's, from nowhere a program knows.
    @Test func itIsLastTime() throws {
        let store = try Store(.inMemory)
        try store.startWorkoutWithoutProgram(at: Self.start, in: Self.zone)
        try Self.log(store, "back-squat", 1, SetValues(pounds: 235, reps: 5), at: Self.moment(5))
        try store.finishWorkout(at: Self.moment(60))

        let last = try #require(try store.lastTimes(of: ["back-squat"])["back-squat"])

        #expect(last.sets == [1: SetValues(pounds: 235, reps: 5)])
        #expect(last.origin == nil)
    }

    /// A run scheduled ahead and ended before its first day still never ran: a workout without a program is not one
    /// of its own.
    @Test func itNeverMakesARunBegun() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try Self.day("2026-08-30"))
        try store.startWorkoutWithoutProgram(at: Self.start, in: Self.zone)
        try store.finishWorkout(at: Self.moment(60))

        try store.endRun(on: try Self.day("2026-08-20"))

        #expect(try store.lastEndedRun() == nil)
        #expect(try store.history().withoutProgram.count == 1)
    }
}
