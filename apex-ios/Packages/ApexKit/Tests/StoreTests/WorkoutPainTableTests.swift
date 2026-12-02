import Foundation
import GRDB
import Testing

@testable import Store

/// The table migration `v12` makes, `workout_pain`: the pain Ben gave a finished workout at Home's check-in. What
/// it takes, and each shape it refuses. Rows go in as SQL, past the store's own statements, as a restore or a later
/// writer could.
struct WorkoutPainTableTests {
    private static let run = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let workoutID = "00000000-0000-4000-8000-000000000001"
    private static let moment = "2026-08-20T14:03:27.123Z"

    private struct Pain {
        var id = "00000000-0000-4000-8000-000000000002"
        var workoutID = WorkoutPainTableTests.workoutID
        var pain = 3
        var ratedAt = WorkoutPainTableTests.moment
        var ratedZone = "Pacific/Honolulu"
        var createdAt = WorkoutPainTableTests.moment
        var updatedAt = WorkoutPainTableTests.moment

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO workout_pain (id, workout_id, pain, rated_at, rated_zone, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [id, workoutID, pain, ratedAt, ratedZone, createdAt, updatedAt]
                )
            }
        }
    }

    @Test(arguments: [0, 5, 10])
    func theTableTakesEveryPainFrom0To10(pain: Int) throws {
        try Pain(pain: pain).insert(into: try migrated())
    }

    @Test(arguments: [-1, 11])
    func aPainOutside0To10IsRefused(pain: Int) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Pain(pain: pain).insert(into: queue) }
    }

    @Test func aPainThatIsNotAWholeNumberIsRefused() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO workout_pain (id, workout_id, pain, rated_at, rated_zone, created_at, updated_at)
                        VALUES (?, ?, 2.5, ?, 'Pacific/Honolulu', ?, ?)
                        """,
                    arguments: [Self.id(2), Self.workoutID, Self.moment, Self.moment, Self.moment])
            }
        }
    }

    @Test func aWorkoutHasOneAnswer() throws {
        let queue = try migrated()
        try Pain().insert(into: queue)
        #expect(throws: DatabaseError.self) { try Pain(id: Self.id(3), pain: 7).insert(into: queue) }
    }

    @Test(arguments: ["", "2026-08-20 14:03", "2026-08-20T14:03:27Z"])
    func aBadMomentOfRatingIsRefused(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Pain(ratedAt: text).insert(into: queue) }
    }

    @Test func aRatingHasAZone() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Pain(ratedZone: "").insert(into: queue) }
    }

    @Test func aRowBelongsToAWorkoutAndCannotChangeBeforeItWasMade() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Pain(updatedAt: "2026-08-20T14:03:27.122Z").insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Pain(id: "Not an id").insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Pain(createdAt: "2026-08-20 14:03").insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Pain(workoutID: Self.id(9)).insert(into: queue) }
    }

    /// `v12` adds a table and leaves what `v11` held as it was.
    @Test func v12KeepsTheWorkoutsBeforeIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v11")
        try insertWorkout(into: queue)
        try Migrations.migrator.migrate(queue, upTo: "v12")

        let count = try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout") }
        #expect(count == 1)
        try Pain().insert(into: queue)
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
                    INSERT INTO workout (id, run_id, week, session_id, started_at, started_zone, finished_at,
                        created_at, updated_at)
                    VALUES (?, ?, 1, 'upper-strength', ?, 'Pacific/Honolulu', ?, ?, ?);
                    """,
                arguments: [
                    Self.run, Self.moment, Self.moment, Self.workoutID, Self.run, Self.moment, Self.moment,
                    Self.moment, Self.moment,
                ]
            )
        }
    }

    /// The schema with a finished workout every row here is of.
    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        try insertWorkout(into: queue)
        return queue
    }
}
