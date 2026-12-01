import Foundation
import GRDB
import Testing

@testable import Store

/// The table migration `v8` makes, `workout_timer`: the timed set running in a workout, one a workout at most.
/// What it takes, and each shape it refuses. Rows go in as SQL, past the store's own statements, as a restore or a
/// later writer could.
struct WorkoutTimerTableTests {
    private static let run = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let workoutID = "00000000-0000-4000-8000-000000000001"
    private static let moment = "2026-08-20T14:03:27.123Z"

    private struct Timer {
        var id = "00000000-0000-4000-8000-000000000002"
        var exerciseID = "copenhagen-plank"
        var number = 1
        var startedAt = WorkoutTimerTableTests.moment
        var zone = "Pacific/Honolulu"
        var createdAt = WorkoutTimerTableTests.moment
        var updatedAt = WorkoutTimerTableTests.moment

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO workout_timer (id, workout_id, exercise_id, set_number, started_at,
                            started_zone, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [
                        id, WorkoutTimerTableTests.workoutID, exerciseID, number, startedAt, zone, createdAt,
                        updatedAt,
                    ]
                )
            }
        }
    }

    @Test func theTableTakesARowInEveryShapeItAsksFor() throws {
        try Timer().insert(into: try migrated())
    }

    @Test func aWorkoutHasOneTimerAtMost() throws {
        let queue = try migrated()
        try Timer().insert(into: queue)
        #expect(throws: DatabaseError.self) { try Timer(id: Self.id(3), number: 2).insert(into: queue) }
    }

    @Test(arguments: ["", "Copenhagen Plank", "copenhagen_plank"])
    func anExerciseIDNotInItsShapeIsRefused(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Timer(exerciseID: text).insert(into: queue) }
    }

    @Test func aSetNumberIsFromOne() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Timer(number: 0).insert(into: queue) }
    }

    @Test(arguments: ["", "2026-08-20 14:03:27", "2026-08-20T14:03:27Z"])
    func aStartNotAnInstantIsRefused(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Timer(startedAt: text).insert(into: queue) }
    }

    @Test func aStartHasItsZone() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Timer(zone: "").insert(into: queue) }
    }

    @Test func aRowBelongsToAWorkoutAndCannotChangeBeforeItWasMade() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Timer(updatedAt: "2026-08-20T14:03:27.122Z").insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Timer(id: "Not an id").insert(into: queue) }
        try queue.write { try $0.execute(sql: "DELETE FROM workout") }
        #expect(throws: DatabaseError.self) { try Timer().insert(into: queue) }
    }

    /// `v8` adds a table and leaves what `v7` held as it was.
    @Test func v8KeepsTheWorkoutsBeforeIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v7")
        try insertWorkout(into: queue)
        try Migrations.migrator.migrate(queue, upTo: "v8")

        let count = try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout") }
        #expect(count == 1)
        try Timer().insert(into: queue)
    }

    private static func id(_ number: Int) -> String {
        "00000000-0000-4000-8000-00000000000\(number)"
    }

    private func insertWorkout(into queue: DatabaseQueue) throws {
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO program_run (id, program_id, started_on, created_at, updated_at)
                    VALUES (?, 'pillars', '2026-08-16', ?, ?);
                    INSERT INTO workout (id, run_id, week, session_id, started_at, started_zone, created_at,
                        updated_at)
                    VALUES (?, ?, 1, 'upper-strength', ?, 'Pacific/Honolulu', ?, ?);
                    """,
                arguments: [
                    Self.run, Self.moment, Self.moment, Self.workoutID, Self.run, Self.moment, Self.moment,
                    Self.moment,
                ]
            )
        }
    }

    /// The schema with a workout every row here is of.
    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        try insertWorkout(into: queue)
        return queue
    }
}
