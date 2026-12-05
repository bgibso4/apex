import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// The table migrations `v17`, `v20` and `v26` make, `workout_change`: an exercise swapped in for a planned one, with
/// why, or added with what Add planned. What it takes, and each shape it refuses. Rows go in as SQL, past the store's own
/// statements, as a restore or a later writer could.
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
        /// What Add planned. Nil leaves the columns out, so the row also goes into `v17`'s table.
        var plan: Plan?
        /// Swap's reason. Nil leaves the column out, so the row also goes in before `v26`.
        var reason: String?

        func insert(into queue: DatabaseQueue) throws {
            var columns = ["id", "workout_id", "exercise_id", "replaces", "created_at", "updated_at"]
            var values: [(any DatabaseValueConvertible)?] = [
                id, WorkoutChangeTableTests.workoutID, exerciseID, replaces, createdAt, updatedAt,
            ]
            if let plan {
                columns += ["planned_sets", "planned_kind", "planned_amount"]
                values += [plan.sets, plan.kind, plan.amount]
            }
            if let reason {
                columns.append("reason")
                values.append(reason)
            }
            let marks = values.map { _ in "?" }.joined(separator: ", ")
            try queue.write { database in
                try database.execute(
                    sql: "INSERT INTO workout_change (\(columns.joined(separator: ", "))) VALUES (\(marks))",
                    arguments: StatementArguments(values)
                )
            }
        }
    }

    /// The three plan columns, each of which a test may leave NULL.
    private struct Plan {
        var sets: Int?
        var kind: String?
        var amount: Int?

        init(_ sets: Int?, _ kind: String?, _ amount: Int?) {
            self.sets = sets
            self.kind = kind
            self.amount = amount
        }
    }

    @Test func anAddKeepsItsPlanWholeAndASwapKeepsNone() throws {
        let queue = try migrated()
        try Change(replaces: nil, plan: Plan(4, "seconds", 30)).insert(into: queue)
        try Change(id: Self.id(3), exerciseID: "lat-pulldown", replaces: nil, plan: Plan(3, "reps", 0)).insert(
            into: queue)
        #expect(throws: DatabaseError.self) { try Change(id: Self.id(4), plan: Plan(3, "reps", 8)).insert(into: queue) }
    }

    @Test func aPlanNotWholeOrNotInItsShapeIsRefused() throws {
        let queue = try migrated()
        let plans = [
            Plan(0, "reps", 8), Plan(3, "laps", 8), Plan(3, "reps", -1), Plan(nil, "reps", 8), Plan(3, nil, 8),
            Plan(3, "reps", nil),
        ]
        for plan in plans {
            #expect(throws: DatabaseError.self) { try Change(replaces: nil, plan: plan).insert(into: queue) }
        }
    }

    /// Every reason the menu has, from `SwapReason` itself: a case added without a migration fails here.
    @Test(arguments: SwapReason.allCases.map(\.rawValue))
    func aSwapKeepsEachReasonTheMenuHas(reason: String) throws {
        try Change(reason: reason).insert(into: try migrated())
    }

    /// A reason not in the menu, in another spelling, empty, or on an add (which no reason explains) is refused.
    @Test(arguments: ["Machine busy", "machine_busy", "it-hurt", "", "ran-out-of-time"])
    func aReasonNotInTheMenuIsRefused(reason: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Change(reason: reason).insert(into: queue) }
    }

    @Test func anAddHasNoReason() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Change(replaces: nil, reason: "machine-busy").insert(into: queue) }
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

    /// `v20` rebuilds the table and keeps its rows as they were, with no plan.
    @Test func v20KeepsTheChangesBeforeIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v18")
        try insertWorkout(into: queue)
        try Change().insert(into: queue)
        try Change(id: Self.id(3), exerciseID: "lat-pulldown", replaces: nil).insert(into: queue)
        try Migrations.migrator.migrate(queue, upTo: "v20")

        let rows = try queue.read {
            try Row.fetchAll($0, sql: "SELECT * FROM workout_change ORDER BY id")
        }
        #expect(rows.map { $0["exercise_id"] as String } == ["dumbbell-row", "lat-pulldown"])
        #expect(rows.map { $0["replaces"] as String? } == ["barbell-row", nil])
        #expect(rows.allSatisfy { ($0["planned_sets"] as Int?) == nil })
        try Change(id: Self.id(4), exerciseID: "face-pulls", replaces: nil, plan: Plan(3, "reps", 0)).insert(
            into: queue)
    }

    /// `v26` adds the reason and keeps every change before it, with none.
    @Test func v26KeepsTheChangesBeforeIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v25")
        try insertWorkout(into: queue)
        try Change().insert(into: queue)
        try Change(id: Self.id(3), exerciseID: "lat-pulldown", replaces: nil, plan: Plan(3, "reps", 8)).insert(
            into: queue)
        try Migrations.migrator.migrate(queue, upTo: "v26")

        let rows = try queue.read { try Row.fetchAll($0, sql: "SELECT * FROM workout_change ORDER BY id") }
        #expect(rows.map { $0["exercise_id"] as String } == ["dumbbell-row", "lat-pulldown"])
        #expect(rows.allSatisfy { ($0["reason"] as String?) == nil })
        #expect(rows.map { $0["planned_sets"] as Int? } == [nil, 3])
        try Change(id: Self.id(4), exerciseID: "face-pulls", replaces: "hammer-curl", reason: "it-hurts").insert(
            into: queue)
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
