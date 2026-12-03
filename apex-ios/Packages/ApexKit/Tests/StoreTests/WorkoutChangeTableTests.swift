import Foundation
import GRDB
import Testing

@testable import Store

/// The table migration `v17` makes, `workout_change`: an exercise swapped in for a planned one, or added. What it
/// takes, and each shape it refuses. Rows go in as SQL, past the store's own statements, as a restore or a later
/// writer could.
struct WorkoutChangeTableTests {
    private static let run = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let workoutID = "00000000-0000-4000-8000-000000000001"
    private static let moment = "2026-08-20T14:03:27.123Z"

    private struct Change {
        var id = "00000000-0000-4000-8000-000000000002"
        var exerciseID = "dumbbell-row"
        var replaces: String? = "barbell-row"
        var createdAt = WorkoutChangeTableTests.moment
        var updatedAt = WorkoutChangeTableTests.moment

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO workout_change (id, workout_id, exercise_id, replaces, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [id, WorkoutChangeTableTests.workoutID, exerciseID, replaces, createdAt, updatedAt]
                )
            }
        }
    }

    @Test func anAddedExerciseAndAnExerciseBenMadeAreTaken() throws {
        let queue = try migrated()
        try Change(replaces: nil).insert(into: queue)
        try Change(id: Self.id(3), exerciseID: Self.run, replaces: nil).insert(into: queue)
    }

    @Test func anExerciseIsInAWorkoutOnce() throws {
        let queue = try migrated()
        try Change().insert(into: queue)
        #expect(throws: DatabaseError.self) { try Change(id: Self.id(3), replaces: nil).insert(into: queue) }
    }

    @Test func aPlannedExerciseIsStoodInForOnce() throws {
        let queue = try migrated()
        try Change().insert(into: queue)
        #expect(throws: DatabaseError.self) {
            try Change(id: Self.id(3), exerciseID: "lat-pulldown").insert(into: queue)
        }
    }

    @Test(arguments: ["", "Dumbbell Row", "dumbbell_row"])
    func anIDNotInItsShapeIsRefused(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Change(exerciseID: text).insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Change(replaces: text).insert(into: queue) }
    }

    @Test func anExerciseNeverStandsInForItself() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Change(replaces: "dumbbell-row").insert(into: queue) }
    }

    @Test func aRowBelongsToAWorkoutAndCannotChangeBeforeItWasMade() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Change(updatedAt: "2026-08-20T14:03:27.122Z").insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Change(id: "Not an id").insert(into: queue) }
        try queue.write { try $0.execute(sql: "DELETE FROM workout") }
        #expect(throws: DatabaseError.self) { try Change().insert(into: queue) }
    }

    /// `v17` adds a table and leaves what `v15` held as it was.
    @Test func v17KeepsTheWorkoutsBeforeIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v15")
        try insertWorkout(into: queue)
        try Migrations.migrator.migrate(queue, upTo: "v17")

        let count = try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout") }
        #expect(count == 1)
        try Change().insert(into: queue)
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
