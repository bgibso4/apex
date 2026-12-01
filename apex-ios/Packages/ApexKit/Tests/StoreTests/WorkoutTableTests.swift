import Foundation
import GRDB
import Testing

@testable import Store

/// The four tables migration `v6` makes (`workout`, `workout_set`, `workout_exercise`, `workout_protocol`): what
/// they take, and each shape they refuse. Rows go in as SQL, past the store's own statements, as a restore or a
/// later writer could put them.
struct WorkoutTableTests {
    private static let run = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let workoutID = "00000000-0000-4000-8000-000000000001"
    private static let moment = "2026-08-20T14:03:27.123Z"
    private static let later = "2026-08-20T15:10:00.000Z"

    private struct Workout {
        var id = WorkoutTableTests.workoutID
        var week = 1
        var sessionID = "upper-strength"
        var startedAt = WorkoutTableTests.moment
        var zone = "Pacific/Honolulu"
        var finishedAt: String?
        var createdAt = WorkoutTableTests.moment
        var updatedAt = WorkoutTableTests.moment

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO workout (id, run_id, week, session_id, started_at, started_zone, finished_at,
                            created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [
                        id, WorkoutTableTests.run, week, sessionID, startedAt, zone, finishedAt, createdAt, updatedAt,
                    ]
                )
            }
        }
    }

    private struct LoggedSet {
        var id = "00000000-0000-4000-8000-000000000002"
        var exerciseID = "barbell-row"
        var number = 1
        var pounds: Double? = 165
        var reps: Int? = 8
        var seconds: Int?
        var meters: Int?
        var loggedAt: String? = WorkoutTableTests.moment
        var zone: String? = "Pacific/Honolulu"
        var restSkipped = 0

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO workout_set (id, workout_id, exercise_id, set_number, pounds, reps, seconds, meters,
                            logged_at, logged_zone, rest_skipped, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [
                        id, WorkoutTableTests.workoutID, exerciseID, number, pounds, reps, seconds, meters, loggedAt,
                        zone, restSkipped, WorkoutTableTests.moment, WorkoutTableTests.moment,
                    ]
                )
            }
        }
    }

    @Test func theTablesTakeAWorkoutItsSetsItsRatingAndItsTicks() throws {
        let queue = try migrated()
        try Workout().insert(into: queue)
        try LoggedSet().insert(into: queue)
        try LoggedSet(id: Self.id(3), number: 2, loggedAt: nil, zone: nil).insert(into: queue)
        try LoggedSet(id: Self.id(4), exerciseID: "plank", pounds: nil, reps: nil, seconds: 45).insert(into: queue)
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO workout_exercise (id, workout_id, exercise_id, rpe, created_at, updated_at)
                    VALUES (?, ?, 'barbell-row', 8, ?, ?);
                    INSERT INTO workout_protocol (id, workout_id, part, name, ticked_at, created_at, updated_at)
                    VALUES (?, ?, 'warm-up', 'Jump Rope', ?, ?, ?);
                    """,
                arguments: [
                    Self.id(5), Self.workoutID, Self.moment, Self.moment, Self.id(6), Self.workoutID, Self.moment,
                    Self.moment, Self.moment,
                ]
            )
        }
    }

    @Test func aWorkoutCanBeFinished() throws {
        try Workout(finishedAt: Self.later).insert(into: try migrated())
    }

    @Test func twoWorkoutsCannotBothBeInProgress() throws {
        let queue = try migrated()
        try Workout().insert(into: queue)

        #expect(throws: DatabaseError.self) {
            try Workout(id: Self.id(7), sessionID: "lower").insert(into: queue)
        }
        try Workout(id: Self.id(8), sessionID: "lower-two", finishedAt: Self.later).insert(into: queue)
    }

    @Test func aSessionOfAWeekIsDoneOnce() throws {
        let queue = try migrated()
        try Workout(finishedAt: Self.later).insert(into: queue)

        #expect(throws: DatabaseError.self) { try Workout(id: Self.id(7)).insert(into: queue) }
        try Workout(id: Self.id(8), week: 2).insert(into: queue)
    }

    @Test(arguments: ["", "Upper Strength", "upper_strength", "upper strength"])
    func aWorkoutRefusesASessionIDNotInItsShape(text: String) throws {
        #expect(throws: DatabaseError.self) { try Workout(sessionID: text).insert(into: try migrated()) }
    }

    @Test func aWorkoutRefusesWeekZeroNoZoneAndAFinishBeforeItsStart() throws {
        #expect(throws: DatabaseError.self) { try Workout(week: 0).insert(into: try migrated()) }
        #expect(throws: DatabaseError.self) { try Workout(zone: "").insert(into: try migrated()) }
        #expect(throws: DatabaseError.self) {
            try Workout(finishedAt: "2026-08-20T14:00:00.000Z").insert(into: try migrated())
        }
        #expect(throws: DatabaseError.self) {
            try Workout(startedAt: "2026-08-20 14:03:27").insert(into: try migrated())
        }
        #expect(throws: DatabaseError.self) {
            try Workout(updatedAt: "2026-08-20T14:00:00.000Z").insert(into: try migrated())
        }
    }

    @Test func aWorkoutBelongsToARun() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)

        #expect(throws: DatabaseError.self) { try Workout().insert(into: queue) }
    }

    @Test func aSetHasOnePlace() throws {
        let queue = try migrated()
        try Workout().insert(into: queue)
        try LoggedSet().insert(into: queue)

        #expect(throws: DatabaseError.self) { try LoggedSet(id: Self.id(9)).insert(into: queue) }
    }

    @Test func aSetRefusesWhatIsNotInItsShape() throws {
        let shapes = [
            LoggedSet(number: 0), LoggedSet(pounds: -1), LoggedSet(pounds: 10_000), LoggedSet(reps: -1),
            LoggedSet(seconds: -1), LoggedSet(meters: -1), LoggedSet(zone: nil), LoggedSet(loggedAt: nil),
            LoggedSet(zone: ""), LoggedSet(restSkipped: 2), LoggedSet(exerciseID: "Barbell Row"),
            LoggedSet(loggedAt: "2026-08-20"),
        ]
        for shape in shapes {
            let queue = try migrated()
            try Workout().insert(into: queue)
            #expect(throws: DatabaseError.self) { try shape.insert(into: queue) }
        }
    }

    @Test func aRatingIsFromSixToTen() throws {
        for rpe in [5, 11] {
            let queue = try migrated()
            try Workout().insert(into: queue)
            #expect(throws: DatabaseError.self) {
                try queue.write { database in
                    try database.execute(
                        sql: """
                            INSERT INTO workout_exercise (id, workout_id, exercise_id, rpe, created_at, updated_at)
                            VALUES (?, ?, 'barbell-row', ?, ?, ?)
                            """,
                        arguments: [Self.id(5), Self.workoutID, rpe, Self.moment, Self.moment]
                    )
                }
            }
        }
    }

    @Test(arguments: ["", "warmup", "Warm-up", "exercises"])
    func aTickIsOfTheWarmUpOrThePostWorkout(part: String) throws {
        let queue = try migrated()
        try Workout().insert(into: queue)

        #expect(throws: DatabaseError.self) {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO workout_protocol (id, workout_id, part, name, ticked_at, created_at, updated_at)
                        VALUES (?, ?, ?, 'Jump Rope', ?, ?, ?)
                        """,
                    arguments: [Self.id(6), Self.workoutID, part, Self.moment, Self.moment, Self.moment]
                )
            }
        }
    }

    /// `v6` adds tables and leaves what `v5` held as it was.
    @Test func v6KeepsTheRunsAndPausesBeforeIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v5")
        try insertRun(into: queue)
        try Migrations.migrator.migrate(queue, upTo: "v6")

        let count = try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM program_run") }
        #expect(count == 1)
        try Workout().insert(into: queue)
    }

    private static func id(_ number: Int) -> String {
        "00000000-0000-4000-8000-00000000000\(number)"
    }

    private func insertRun(into queue: DatabaseQueue) throws {
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO program_run (id, program_id, started_on, created_at, updated_at)
                    VALUES (?, 'pillars', '2026-08-16', ?, ?)
                    """,
                arguments: [Self.run, Self.moment, Self.moment]
            )
        }
    }

    /// The schema with the run every workout here is of.
    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        try insertRun(into: queue)
        return queue
    }
}
