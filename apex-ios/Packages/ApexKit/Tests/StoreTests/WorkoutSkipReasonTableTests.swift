import Foundation
import GRDB
import Testing

@testable import Store

/// The table migration `v10` makes, `workout_skip_reason`: why Ben skipped an exercise of a workout, one an
/// exercise. What it takes, and each shape it refuses. Rows go in as SQL, past the store's own
/// statements, as a restore or a later writer could.
struct WorkoutSkipReasonTableTests {
    private static let run = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let workoutID = "00000000-0000-4000-8000-000000000001"
    private static let moment = "2026-08-20T14:03:27.123Z"

    private struct Reason {
        var id = "00000000-0000-4000-8000-000000000002"
        var exerciseID = "barbell-row"
        var reason = "ran-out-of-time"
        var createdAt = WorkoutSkipReasonTableTests.moment
        var updatedAt = WorkoutSkipReasonTableTests.moment

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO workout_skip_reason (id, workout_id, exercise_id, reason, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [id, WorkoutSkipReasonTableTests.workoutID, exerciseID, reason, createdAt, updatedAt]
                )
            }
        }
    }

    @Test(arguments: ["ran-out-of-time", "no-equipment", "machine-busy", "it-hurt"])
    func theTableTakesEveryReason(reason: String) throws {
        let queue = try migrated()
        try Reason(reason: reason).insert(into: queue)
    }

    @Test func anExerciseHasOneReasonAWorkout() throws {
        let queue = try migrated()
        try Reason().insert(into: queue)
        try Reason(id: Self.id(3), exerciseID: "hammer-curl").insert(into: queue)
        #expect(throws: DatabaseError.self) { try Reason(id: Self.id(4), reason: "it-hurt").insert(into: queue) }
    }

    @Test(arguments: ["", "Barbell Row", "barbell_row"])
    func anExerciseIDNotInItsShapeIsRefused(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Reason(exerciseID: text).insert(into: queue) }
    }

    @Test(arguments: ["", "Ran out of time", "tired"])
    func aReasonIsOneOfTheMenus(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Reason(reason: text).insert(into: queue) }
    }

    @Test func aRowBelongsToAWorkoutAndCannotChangeBeforeItWasMade() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Reason(updatedAt: "2026-08-20T14:03:27.122Z").insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Reason(id: "Not an id").insert(into: queue) }
        try queue.write { try $0.execute(sql: "DELETE FROM workout") }
        #expect(throws: DatabaseError.self) { try Reason().insert(into: queue) }
    }

    /// `v10` adds a table and leaves what `v9` held as it was.
    @Test func v10KeepsTheWorkoutsBeforeIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v9")
        try insertWorkout(into: queue)
        try Migrations.migrator.migrate(queue, upTo: "v10")

        let count = try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout") }
        #expect(count == 1)
        try Reason().insert(into: queue)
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
