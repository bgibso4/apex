import Foundation
import GRDB
import Testing

@testable import Store

/// The table migration `v15` makes, `workout_order`: the place Ben gave each slot of a workout in Reorder, one a
/// slot. What it takes, and each shape it refuses. Rows go in as SQL, past the store's own statements, as a restore
/// or a later writer could.
struct WorkoutOrderTableTests {
    private static let run = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let workoutID = "00000000-0000-4000-8000-000000000001"
    private static let moment = "2026-08-20T14:03:27.123Z"

    private struct Place {
        var id = "00000000-0000-4000-8000-000000000002"
        var slotID = "barbell-row"
        var position = 0
        var createdAt = WorkoutOrderTableTests.moment
        var updatedAt = WorkoutOrderTableTests.moment

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO workout_order (id, workout_id, slot_id, position, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [id, WorkoutOrderTableTests.workoutID, slotID, position, createdAt, updatedAt]
                )
            }
        }
    }

    @Test func aSlotHasOnePlaceAWorkout() throws {
        let queue = try migrated()
        try Place().insert(into: queue)
        try Place(id: Self.id(3), slotID: "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b", position: 1).insert(into: queue)
        #expect(throws: DatabaseError.self) { try Place(id: Self.id(4), position: 2).insert(into: queue) }
    }

    @Test(arguments: ["", "Barbell Row", "barbell_row"])
    func aSlotIDNotInItsShapeIsRefused(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Place(slotID: text).insert(into: queue) }
    }

    @Test func aPlaceIsNeverBelowZero() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Place(position: -1).insert(into: queue) }
    }

    @Test func aRowBelongsToAWorkoutAndCannotChangeBeforeItWasMade() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Place(updatedAt: "2026-08-20T14:03:27.122Z").insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Place(id: "Not an id").insert(into: queue) }
        try queue.write { try $0.execute(sql: "DELETE FROM workout") }
        #expect(throws: DatabaseError.self) { try Place().insert(into: queue) }
    }

    /// `v15` adds a table and leaves what `v14` held as it was.
    @Test func v15KeepsTheWorkoutsBeforeIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v14")
        try insertWorkout(into: queue)
        try Migrations.migrator.migrate(queue, upTo: "v15")

        let count = try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout") }
        #expect(count == 1)
        try Place().insert(into: queue)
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
