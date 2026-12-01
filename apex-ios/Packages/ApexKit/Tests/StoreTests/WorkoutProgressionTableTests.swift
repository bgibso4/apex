import Foundation
import GRDB
import Testing

@testable import Store

/// The table migration `v9` makes, `workout_progression`: Ben's answer to an exercise's progression prompt in a
/// workout, one an exercise. What it takes, and each shape it refuses. Rows go in as SQL, past the store's own
/// statements, as a restore or a later writer could.
struct WorkoutProgressionTableTests {
    private static let run = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let workoutID = "00000000-0000-4000-8000-000000000001"
    private static let moment = "2026-08-20T14:03:27.123Z"

    private struct Answer {
        var id = "00000000-0000-4000-8000-000000000002"
        var exerciseID = "barbell-row"
        var direction = "up"
        var pounds = 170.0
        var taken = 1
        var createdAt = WorkoutProgressionTableTests.moment
        var updatedAt = WorkoutProgressionTableTests.moment

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO workout_progression (id, workout_id, exercise_id, direction, pounds, taken,
                            created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [
                        id, WorkoutProgressionTableTests.workoutID, exerciseID, direction, pounds, taken, createdAt,
                        updatedAt,
                    ]
                )
            }
        }
    }

    @Test func theTableTakesARowInEveryShapeItAsksFor() throws {
        let queue = try migrated()
        try Answer().insert(into: queue)
        try Answer(id: Self.id(3), exerciseID: "hammer-curl", direction: "down", pounds: 27.5, taken: 0)
            .insert(into: queue)
    }

    @Test func anExerciseIsAnsweredOnceAWorkout() throws {
        let queue = try migrated()
        try Answer().insert(into: queue)
        #expect(throws: DatabaseError.self) { try Answer(id: Self.id(3), taken: 0).insert(into: queue) }
    }

    @Test(arguments: ["", "Barbell Row", "barbell_row"])
    func anExerciseIDNotInItsShapeIsRefused(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Answer(exerciseID: text).insert(into: queue) }
    }

    @Test(arguments: ["", "Up", "same"])
    func aDirectionIsUpOrDown(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Answer(direction: text).insert(into: queue) }
    }

    @Test(arguments: [0.0, -5, 10_000])
    func aWeightOfferedIsAboveNothingAndUnderTenThousand(pounds: Double) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Answer(pounds: pounds).insert(into: queue) }
    }

    @Test func takenIsYesOrNo() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Answer(taken: 2).insert(into: queue) }
    }

    @Test func aRowBelongsToAWorkoutAndCannotChangeBeforeItWasMade() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Answer(updatedAt: "2026-08-20T14:03:27.122Z").insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Answer(id: "Not an id").insert(into: queue) }
        try queue.write { try $0.execute(sql: "DELETE FROM workout") }
        #expect(throws: DatabaseError.self) { try Answer().insert(into: queue) }
    }

    /// `v9` adds a table and leaves what `v8` held as it was.
    @Test func v9KeepsTheWorkoutsBeforeIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v8")
        try insertWorkout(into: queue)
        try Migrations.migrator.migrate(queue, upTo: "v9")

        let count = try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout") }
        #expect(count == 1)
        try Answer().insert(into: queue)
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
