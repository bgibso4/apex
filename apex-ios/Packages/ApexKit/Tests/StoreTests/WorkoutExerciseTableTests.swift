import Foundation
import GRDB
import Testing

@testable import Store

/// The table migration `v7` makes, `workout_exercise`: an exercise's RPE in a workout. What it takes, and each
/// shape it refuses. Rows go in as SQL, past the store's own statements, as a restore or a later writer could.
struct WorkoutExerciseTableTests {
    private static let run = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let workoutID = "00000000-0000-4000-8000-000000000001"
    private static let moment = "2026-08-20T14:03:27.123Z"

    private struct Rating {
        var id = "00000000-0000-4000-8000-000000000002"
        var exerciseID = "barbell-row"
        var rpe: Int? = 8
        var createdAt = WorkoutExerciseTableTests.moment
        var updatedAt = WorkoutExerciseTableTests.moment

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO workout_exercise (id, workout_id, exercise_id, rpe, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [id, WorkoutExerciseTableTests.workoutID, exerciseID, rpe, createdAt, updatedAt]
                )
            }
        }
    }

    @Test(arguments: [6, 7, 8, 9, 10])
    func anExerciseTakesAnRPEFromSixToTen(rpe: Int) throws {
        try Rating(rpe: rpe).insert(into: try migrated())
    }

    @Test func anExerciseCanBeUnrated() throws {
        try Rating(rpe: nil).insert(into: try migrated())
    }

    @Test(arguments: [0, 5, 11])
    func anRPEOutsideSixToTenIsRefused(rpe: Int) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Rating(rpe: rpe).insert(into: queue) }
    }

    @Test func anExerciseHasOneRowAWorkout() throws {
        let queue = try migrated()
        try Rating().insert(into: queue)
        #expect(throws: DatabaseError.self) { try Rating(id: Self.id(3), rpe: 9).insert(into: queue) }
        try Rating(id: Self.id(4), exerciseID: "plank").insert(into: queue)
    }

    @Test(arguments: ["", "Barbell Row", "barbell_row"])
    func anExerciseIDNotInItsShapeIsRefused(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Rating(exerciseID: text).insert(into: queue) }
    }

    @Test func aRowBelongsToAWorkoutAndCannotChangeBeforeItWasMade() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Rating(updatedAt: "2026-08-20T14:03:27.122Z").insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Rating(id: "Not an id").insert(into: queue) }
        try queue.write { try $0.execute(sql: "DELETE FROM workout") }
        #expect(throws: DatabaseError.self) { try Rating().insert(into: queue) }
    }

    /// `v7` adds a table and leaves what `v6` held as it was.
    @Test func v7KeepsTheWorkoutsBeforeIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v6")
        try insertWorkout(into: queue)
        try Migrations.migrator.migrate(queue, upTo: "v7")

        let count = try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout") }
        #expect(count == 1)
        try Rating().insert(into: queue)
    }

    /// Edit sets' count (migration `v21`, plan 2026-12-03-edit-sets): none, the plan's count, or 1 and up.
    @Test(arguments: [nil, 1, 3, 12] as [Int?])
    func anExerciseTakesASetCountOfOneAndUpOrNone(sets: Int?) throws {
        let queue = try migrated()
        try Rating().insert(into: queue)
        try queue.write {
            try $0.execute(sql: "UPDATE workout_exercise SET sets = ?", arguments: [sets])
        }
    }

    @Test(arguments: [0, -1])
    func aSetCountUnderOneIsRefused(sets: Int) throws {
        let queue = try migrated()
        try Rating().insert(into: queue)
        #expect(throws: DatabaseError.self) {
            try queue.write { try $0.execute(sql: "UPDATE workout_exercise SET sets = ?", arguments: [sets]) }
        }
    }

    /// The migration after `v20` adds the count and leaves every row before it with none: the plan's count, so
    /// every workout already stored reads as it did.
    @Test func theSetCountKeepsTheRowsBeforeIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v20")
        try insertWorkout(into: queue)
        try Rating().insert(into: queue)
        try Migrations.migrator.migrate(queue)

        let row = try queue.read { try Row.fetchOne($0, sql: "SELECT rpe, sets FROM workout_exercise") }
        #expect(row?["rpe"] as Int? == 8)
        #expect(row?["sets"] as Int? == nil)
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
