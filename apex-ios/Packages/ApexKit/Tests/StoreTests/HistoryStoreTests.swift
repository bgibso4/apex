import Core
import Foundation
import GRDB
import Synchronization
import Testing
import Training

@testable import Store

/// History's read (`HistoryStorage.history()`): every finished workout, beside its run, in one read.
struct HistoryStoreTests {
    private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt
    private static let first = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z

    private static func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }
    private static func moment(days: Int, minutes: Double = 0) -> Date {
        first.addingTimeInterval(Double(days) * 86_400 + minutes * 60)
    }

    /// Does session `session` of week `week` on `days` after the first, logging one set of the squat.
    private func workout(_ store: Store, week: Int, _ session: String, days: Int, finished: Bool = true) throws {
        try store.startWorkout(week: week, sessionID: session, at: Self.moment(days: days), in: Self.zone)
        try store.logSet(
            exerciseID: "back-squat",
            number: 1,
            values: SetValues(pounds: 225, reps: 5),
            at: Self.moment(days: days, minutes: 10),
            in: Self.zone
        )
        if finished { try store.finishWorkout(at: Self.moment(days: days, minutes: 60)) }
    }

    @Test func anEmptyStoreHasNoHistory() throws {
        #expect(try Store(.inMemory).history() == WorkoutHistory(runs: []))
    }

    @Test func aWorkoutInProgressIsNotHistory() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: Self.day("2026-08-16"))
        try workout(store, week: 1, "upper", days: 0, finished: false)

        #expect(try store.history() == WorkoutHistory(runs: []))
    }

    /// The days a finished workout counts for, of every run, as History's own workouts give them: the done days of
    /// Calendar and both week strips. Its date where he was (a late evening in Chicago is that day, not UTC's next),
    /// and never a workout still open.
    @Test func theFinishedWorkoutDaysAreHistorysDays() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "foundations", on: Self.day("2026-08-16"))
        try workout(store, week: 1, "a", days: 0)
        try store.endRun(on: Self.day("2026-08-20"))
        try store.startRun(of: "pillars", on: Self.day("2026-08-20"))
        // 23:30 in Chicago on Aug 21, 04:30 UTC on Aug 22.
        let late = Self.moment(days: 1, minutes: 870)
        try store.startWorkout(week: 1, sessionID: "upper", at: late, in: Self.zone)
        try store.finishWorkout(at: late.addingTimeInterval(1_200))
        try workout(store, week: 1, "lower", days: 3, finished: false)

        let days = try store.finishedWorkoutDays()

        #expect(days == [try Self.day("2026-08-20"), try Self.day("2026-08-21")])
        #expect(days == Set(try store.history().workouts.map(\.day)))
    }

    /// A run says the day it ended, and the run the app is on that it has not: Progress counts no session of a run
    /// as due after its last day.
    @Test func aRunSaysTheDayItEnded() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "foundations", on: Self.day("2026-08-16"))
        try workout(store, week: 1, "a", days: 0)
        try store.endRun(on: Self.day("2026-08-22"))
        try store.startRun(of: "pillars", on: Self.day("2026-08-23"))
        try workout(store, week: 1, "upper", days: 4)

        let history = try store.history().runs

        #expect(history.map(\.endedOn) == [try Self.day("2026-08-22"), nil])
    }

    /// Every run with a finished workout, oldest first, each with its own workouts and what they hold; a run with
    /// none is left out.
    @Test func everyRunComesWithItsFinishedWorkouts() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "foundations", on: Self.day("2026-08-16"))
        try workout(store, week: 1, "a", days: 0)
        try workout(store, week: 1, "b", days: 2)
        try store.startRun(of: "rebuild", on: Self.day("2026-08-23"))
        try store.startRun(of: "pillars", on: Self.day("2026-08-23"))
        try workout(store, week: 1, "upper", days: 4)

        let history = try store.history().runs

        #expect(history.map(\.run.programID) == ["foundations", "pillars"])
        #expect(history[0].workouts.map(\.place?.sessionID) == ["a", "b"])
        #expect(history[1].workouts.map(\.place?.sessionID) == ["upper"])
        let sets = history[1].workouts[0].sets
        #expect(sets.map(\.values) == [SetValues(pounds: 225, reps: 5)])
        #expect(sets.map(\.isLogged) == [true])
        #expect(history[1].workouts[0].finishedAt == Self.moment(days: 4, minutes: 60))
    }

    /// A finished workout comes with what was swapped in and added (`WorkoutRecord.changes`).
    @Test func aWorkoutComesWithWhatWasSwappedInAndAdded() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: Self.day("2026-08-16"))
        let made = try store.add(ExerciseFields(name: "Sled Push", equipment: .other))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.moment(days: 0), in: Self.zone)
        try store.swap("barbell-row", for: "dumbbell-row")
        try store.addToWorkout(made, plan: WorkoutChange.Plan(last: nil), order: nil)
        try store.finishWorkout(at: Self.moment(days: 0, minutes: 60))

        let changes = try #require(try store.history().runs.first?.workouts.first).changes
        // Two changes made in one millisecond have no order of their own: each is looked for.
        #expect(changes.count == 2)
        #expect(changes.contains(WorkoutChange(exerciseID: "dumbbell-row", replaces: "barbell-row")))
        #expect(changes.first { $0.exerciseID == made }?.stored?.name == "Sled Push")
    }

    /// Each workout comes with its own sets, ratings and ticked protocols (the Program summary's Protocols), never
    /// another's.
    @Test func eachWorkoutHasItsOwnSetsAndRatings() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: Self.day("2026-08-16"))
        for (days, pounds, rpe) in [(0, 225.0, 8), (1, 235.0, 9)] {
            try store.startWorkout(week: 1, sessionID: "day-\(days)", at: Self.moment(days: days), in: Self.zone)
            try store.logSet(
                exerciseID: "back-squat",
                number: 1,
                values: SetValues(pounds: pounds, reps: 5),
                at: Self.moment(days: days, minutes: 5),
                in: Self.zone
            )
            try store.rate(exerciseID: "back-squat", rpe: rpe)
            try store.tick(ProtocolTick(.warmUp, "Jump Rope \(days)"), at: Self.moment(days: days), in: Self.zone)
            try store.finishWorkout(at: Self.moment(days: days, minutes: 60))
        }

        let workouts = try store.history().runs.flatMap(\.workouts)

        #expect(workouts.map(\.place?.sessionID) == ["day-0", "day-1"])
        #expect(workouts.map { $0.sets.map(\.values.pounds) } == [[225], [235]])
        #expect(workouts.map(\.ratings) == [["back-squat": 8], ["back-squat": 9]])
        #expect(
            workouts.map(\.ticked) == [[ProtocolTick(.warmUp, "Jump Rope 0")], [ProtocolTick(.warmUp, "Jump Rope 1")]])
    }

    @Test func aDeletedWorkoutIsGone() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: Self.day("2026-08-16"))
        try workout(store, week: 1, "upper", days: 0)
        try workout(store, week: 1, "lower", days: 1)
        try store.deleteFinished("upper")

        #expect(try store.history().runs.flatMap(\.workouts).map(\.place?.sessionID) == ["lower"])
    }

    /// A workout's planned day is worked out from its run's pauses and week starts, so they come with it.
    @Test func aRunComesWithItsPausesAndWeekStarts() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: Self.day("2026-08-16"))
        try workout(store, week: 1, "upper", days: 0)
        try store.pauseRun(on: Self.day("2026-08-21"))
        try store.resumeRun(on: Self.day("2026-08-25"))
        try store.chooseWeekStart(.monday, on: Self.day("2026-08-26"))

        let history = try store.history().runs
        let run = try #require(history.first).run
        let current = try store.currentRun()
        #expect(run == current)
        #expect(run.pauses.count == 1)
        #expect(run.weekStarts.count == 1)
    }

    /// What keeps the read fast (the lead, 2026-12-01): a fixed number of statements, whatever the number of
    /// workouts, never a few for each. A time is not asserted here: CI's runners are far slower than this Mac, and a
    /// time limit is Ben's. Measured by hand on 2026-12-01: see the plan's notes.
    @Test func theReadRunsAsManyStatementsForThreeWorkoutsAsForThreeHundred() throws {
        #expect(try statements(readingWorkouts: 3) == statements(readingWorkouts: 300))
    }

    /// How many statements `history()` runs over one run of `count` finished workouts of 27 logged sets each (300
    /// is about two years of training: 8,100 sets). Written straight to the tables, as a backup would bring them.
    private func statements(readingWorkouts count: Int) throws -> Int {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: Self.day("2024-12-01"))
        try store.queue.write { database in
            let runID: String = try #require(try String.fetchOne(database, sql: "SELECT id FROM program_run"))
            for index in 0..<count {
                let workoutID = Stored.id(UUID())
                let start = Stored.instant(Self.moment(days: index * 2))
                let end = Stored.instant(Self.moment(days: index * 2, minutes: 70))
                try database.execute(
                    sql: """
                        INSERT INTO workout (id, run_id, week, session_id, started_at, started_zone, finished_at,
                            created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, 'America/Chicago', ?, ?, ?)
                        """,
                    arguments: [workoutID, runID, index / 4 + 1, "session-\(index % 4)", start, end, end, end])
                for set in 0..<27 {
                    try database.execute(
                        sql: """
                            INSERT INTO workout_set (id, workout_id, exercise_id, set_number, pounds, reps,
                                logged_at, logged_zone, created_at, updated_at)
                            VALUES (?, ?, ?, ?, 185, 8, ?, 'America/Chicago', ?, ?)
                            """,
                        arguments: [Stored.id(UUID()), workoutID, "exercise-\(set / 3)", set % 3 + 1, end, end, end])
                }
            }
        }
        let counted = Mutex(0)
        store.queue.inDatabase { database in
            database.trace { event in
                if case .statement = event { counted.withLock { $0 += 1 } }
            }
        }
        let history = try store.history().runs
        #expect(history.flatMap(\.workouts).flatMap(\.sets).count == count * 27)
        return counted.withLock { $0 }
    }
}
