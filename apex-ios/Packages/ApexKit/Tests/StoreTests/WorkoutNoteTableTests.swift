import Foundation
import GRDB
import Testing

@testable import Store

/// The table migration `v11` makes, `workout_note`: what Ben wrote about a workout, its own note (`exercise_id`
/// NULL) and one an exercise. What it takes, and each shape it refuses. Rows go in as SQL, past the store's own
/// statements, as a restore or a later writer could.
struct WorkoutNoteTableTests {
    private static let run = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let workoutID = "00000000-0000-4000-8000-000000000001"
    private static let moment = "2026-08-20T14:03:27.123Z"

    private struct Note {
        var id = "00000000-0000-4000-8000-000000000002"
        var exerciseID: String? = "barbell-row"
        var text = "Chalk next time."
        var createdAt = WorkoutNoteTableTests.moment
        var updatedAt = WorkoutNoteTableTests.moment

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO workout_note (id, workout_id, exercise_id, text, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [id, WorkoutNoteTableTests.workoutID, exerciseID, text, createdAt, updatedAt]
                )
            }
        }
    }

    @Test func theTableTakesTheWorkoutsOwnNoteAndAnExercises() throws {
        let queue = try migrated()
        try Note(exerciseID: nil).insert(into: queue)
        try Note(id: Self.id(3)).insert(into: queue)
    }

    @Test func aWorkoutHasOneNoteOfItsOwn() throws {
        let queue = try migrated()
        try Note(exerciseID: nil).insert(into: queue)
        #expect(throws: DatabaseError.self) { try Note(id: Self.id(3), exerciseID: nil).insert(into: queue) }
    }

    @Test func anExerciseHasOneNoteAWorkout() throws {
        let queue = try migrated()
        try Note().insert(into: queue)
        try Note(id: Self.id(3), exerciseID: "hammer-curl").insert(into: queue)
        #expect(throws: DatabaseError.self) { try Note(id: Self.id(4)).insert(into: queue) }
    }

    @Test(arguments: ["", "Barbell Row", "barbell_row"])
    func anExerciseIDNotInItsShapeIsRefused(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Note(exerciseID: text).insert(into: queue) }
    }

    @Test(arguments: ["", "   "])
    func anEmptyNoteIsRefused(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Note(text: text).insert(into: queue) }
    }

    @Test func aRowBelongsToAWorkoutAndCannotChangeBeforeItWasMade() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Note(updatedAt: "2026-08-20T14:03:27.122Z").insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Note(id: "Not an id").insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Note(createdAt: "2026-08-20 14:03").insert(into: queue) }
        try queue.write { try $0.execute(sql: "DELETE FROM workout") }
        #expect(throws: DatabaseError.self) { try Note().insert(into: queue) }
    }

    /// `v11` adds a table and leaves what `v10` held as it was.
    @Test func v11KeepsTheWorkoutsBeforeIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v10")
        try insertWorkout(into: queue)
        try Migrations.migrator.migrate(queue, upTo: "v11")

        let count = try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout") }
        #expect(count == 1)
        try Note().insert(into: queue)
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
