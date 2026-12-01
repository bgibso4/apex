import Core
import Foundation
import Store
import Testing
import Training

/// What the live workout's second part writes and reads: the set editor's changes to several sets at once, an
/// exercise's RPE, and what was done in an exercise the last time (5A: the weight it starts from, and the card's
/// "Last …" line).
struct WorkoutRatingAndLastTimeTests {
    private static let zone = TimeZone(identifier: "Pacific/Honolulu") ?? .gmt
    private static let started = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z

    private static func moment(_ minutes: Double) -> Date { started.addingTimeInterval(minutes * 60) }

    private func runStarted() throws -> Store {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        return store
    }

    /// A workout of session `id`, started `minutes` after the first, logging `sets` of `exercise` in order.
    private struct Done {
        var id = "upper"
        var week = 1
        var minutes: Double = 0
        var exercise = "barbell-row"
        var sets: [SetValues] = []
        var rpe: Int?
        var finishes = true

        func write(to store: Store) throws {
            let zone = WorkoutRatingAndLastTimeTests.zone
            try store.startWorkout(
                week: week, sessionID: id, at: WorkoutRatingAndLastTimeTests.moment(minutes), in: zone)
            for (index, values) in sets.enumerated() {
                try store.logSet(
                    exerciseID: exercise,
                    number: index + 1,
                    values: values,
                    at: WorkoutRatingAndLastTimeTests.moment(minutes + Double(index)),
                    in: zone
                )
            }
            if let rpe { try store.rate(exerciseID: exercise, rpe: rpe) }
            if finishes { try store.finishWorkout(at: WorkoutRatingAndLastTimeTests.moment(minutes + 30)) }
        }
    }

    @Test func savingSeveralSetsWritesEachAndKeepsWhetherItIsLogged() throws {
        let store = try runStarted()
        try Done(sets: [SetValues(pounds: 60, reps: 8)], finishes: false).write(to: store)

        let heavier = SetValues(pounds: 62.5, reps: 8)
        try store.saveSets(exerciseID: "barbell-row", [1: heavier, 2: heavier, 3: heavier])

        let sets = try #require(try store.openWorkout()?.sets)
        #expect(sets.map(\.number) == [1, 2, 3])
        #expect(sets.allSatisfy { $0.values == SetValues(pounds: 62.5, reps: 8) })
        #expect(sets.map(\.isLogged) == [true, false, false])
    }

    @Test func anExerciseIsRatedAndRatedAgainInPlace() throws {
        let store = try runStarted()
        try Done(finishes: false).write(to: store)

        try store.rate(exerciseID: "barbell-row", rpe: 7)
        try store.rate(exerciseID: "barbell-row", rpe: 9)
        try store.rate(exerciseID: "plank", rpe: 8)

        #expect(try store.openWorkout()?.ratings == ["barbell-row": 9, "plank": 8])
    }

    @Test func discardingTakesTheRatingsWithIt() throws {
        let store = try runStarted()
        try Done(sets: [SetValues(pounds: 60, reps: 8)], rpe: 8, finishes: false).write(to: store)

        try store.discardWorkout()
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.moment(60), in: Self.zone)

        #expect(try store.openWorkout()?.ratings == [:])
    }

    @Test func withNoWorkoutInProgressARatingWritesNothing() throws {
        let store = try runStarted()
        try store.rate(exerciseID: "barbell-row", rpe: 8)
        #expect(try store.openWorkout() == nil)
    }

    @Test func theLastTimeIsTheLatestFinishedWorkoutThatLoggedTheExercise() throws {
        let store = try runStarted()
        try Done(sets: [SetValues(pounds: 155, reps: 8)], rpe: 9).write(to: store)
        let row = [SetValues(pounds: 160, reps: 8), SetValues(pounds: 160, reps: 7)]
        try Done(id: "lower", minutes: 1440, sets: row, rpe: 8).write(to: store)
        try Done(week: 2, minutes: 2880, exercise: "plank", sets: [SetValues(seconds: 45)]).write(to: store)
        // In progress: never the last time.
        try Done(id: "lower", week: 2, minutes: 4320, sets: [SetValues(pounds: 170, reps: 8)], finishes: false)
            .write(to: store)

        let last = try store.lastTimes(of: ["barbell-row", "plank", "hammer-curl"])

        #expect(
            last["barbell-row"]
                == LastTime(sets: [SetValues(pounds: 160, reps: 8), SetValues(pounds: 160, reps: 7)], rpe: 8))
        #expect(last["plank"] == LastTime(sets: [SetValues(seconds: 45)], rpe: nil))
        #expect(last["hammer-curl"] == nil)
    }

    /// An exercise's history is the exercise's, whichever program it was done in.
    @Test func theLastTimeOutlivesItsRun() throws {
        let store = try runStarted()
        try Done(sets: [SetValues(pounds: 155, reps: 8)]).write(to: store)
        try store.startRun(of: "functional-athlete", on: try #require(Day(iso: "2026-08-30")))

        #expect(try store.lastTimes(of: ["barbell-row"])["barbell-row"]?.sets == [SetValues(pounds: 155, reps: 8)])
    }

    /// A set entered but never ticked was not done.
    @Test func onlyLoggedSetsCount() throws {
        let store = try runStarted()
        try Done(sets: [SetValues(pounds: 155, reps: 8)], finishes: false).write(to: store)
        try store.saveSets(exerciseID: "barbell-row", [2: SetValues(pounds: 200, reps: 8)])
        try store.finishWorkout(at: Self.moment(30))

        #expect(try store.lastTimes(of: ["barbell-row"])["barbell-row"]?.sets == [SetValues(pounds: 155, reps: 8)])
    }
}
