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
        var pounds: Double? = 170
        /// A timed set's answer: its column is left out while nil, so the row also goes in before `v24`.
        var seconds: Int?
        var taken = 1
        var createdAt = WorkoutProgressionTableTests.moment
        var updatedAt = WorkoutProgressionTableTests.moment

        func insert(into queue: DatabaseQueue) throws {
            var columns = "id, workout_id, exercise_id, direction, pounds, taken, created_at, updated_at"
            var values: [(any DatabaseValueConvertible)?] = [
                id, WorkoutProgressionTableTests.workoutID, exerciseID, direction, pounds, taken, createdAt, updatedAt,
            ]
            if let seconds {
                columns += ", seconds"
                values.append(seconds)
            }
            let marks = values.map { _ in "?" }.joined(separator: ", ")
            try queue.write { database in
                try database.execute(
                    sql: "INSERT INTO workout_progression (\(columns)) VALUES (\(marks))",
                    arguments: StatementArguments(values))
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

    @Test func aTimedAnswerIsItsSecondsAlone() throws {
        let queue = try migrated()
        try Answer(pounds: nil, seconds: 60).insert(into: queue)
    }

    @Test func anAnswerWithBothPoundsAndSecondsIsRefused() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Answer(seconds: 60).insert(into: queue) }
    }

    @Test func anAnswerWithNeitherIsRefused() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Answer(pounds: nil).insert(into: queue) }
    }

    @Test(arguments: [0, -5, 86_400])
    func aTimeOfferedIsAboveNothingAndUnderADay(seconds: Int) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Answer(pounds: nil, seconds: seconds).insert(into: queue) }
    }

    /// `v24` rebuilds the table to let an answer be a time: every answer before it, in pounds, is kept as it was.
    @Test func v24KeepsEveryAnswerInPounds() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v23")
        try insertWorkout(into: queue)
        try Answer().insert(into: queue)
        try Answer(id: Self.id(3), exerciseID: "hammer-curl", direction: "down", pounds: 27.5, taken: 0)
            .insert(into: queue)

        try Migrations.migrator.migrate(queue, upTo: "v24")

        let rows = try queue.read { database in
            try Row.fetchAll(
                database,
                sql:
                    "SELECT exercise_id, direction, pounds, seconds, taken, created_at, updated_at FROM workout_progression ORDER BY id"
            )
        }
        #expect(rows.map { $0["exercise_id"] as String } == ["barbell-row", "hammer-curl"])
        #expect(rows.map { $0["pounds"] as Double? } == [170, 27.5])
        #expect(rows.map { $0["seconds"] as Int? } == [nil, nil])
        #expect(rows.map { $0["taken"] as Int } == [1, 0])
        #expect(rows.allSatisfy { ($0["updated_at"] as String) == Self.moment })
        #expect(throws: DatabaseError.self) { try Answer(id: Self.id(4)).insert(into: queue) }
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
