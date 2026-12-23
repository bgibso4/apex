import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// What migration `v29` added to the exercise tables (build plan step 2, the catalogue page, 2026-12-22): how a set
/// is counted and what weight it takes, the catalogue's equipment and muscles, and the 15 s step for an added one.
/// An added exercise always says both; an edit of a built-in may say neither, "as the library says".
struct ExerciseCatalogueTableTests {
    private static let id = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let moment = "2026-08-20T14:03:27.123Z"
    private static let countings = ["reps", "time-hold", "time-work", "time-unclocked", "distance", "round"]
    private static let weights = ["none", "whole", "added"]

    private func add(
        _ id: String = id,
        equipment: String? = nil,
        countedBy: String? = "reps",
        weight: String? = "whole",
        step: Double = 5,
        into queue: DatabaseQueue
    ) throws {
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO exercise (id, name, equipment, counted_by, weight, lift_type, progression_step,
                        created_at, updated_at)
                    VALUES (?, 'Sled Push', ?, ?, ?, 'automatic', ?, ?, ?)
                    """,
                arguments: [id, equipment, countedBy, weight, step, Self.moment, Self.moment])
        }
    }

    private func edit(
        _ id: String = "back-squat",
        equipment: String? = nil,
        countedBy: String? = nil,
        weight: String? = nil,
        into queue: DatabaseQueue
    ) throws {
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO exercise_edit (exercise_id, name, equipment, counted_by, weight, lift_type,
                        progression_step, created_at, updated_at)
                    VALUES (?, 'Back Squat', ?, ?, ?, 'automatic', 5, ?, ?)
                    """,
                arguments: [id, equipment, countedBy, weight, Self.moment, Self.moment])
        }
    }

    /// A UUID of its own for the `index`th row of a test.
    private func id(_ index: Int) -> String {
        "00000000-0000-4000-8000-\(String(format: "%012d", index))"
    }

    @Test func anAddedExerciseTakesEveryCountingAndWeightAndRefusesNoneOrAnother() throws {
        let queue = try migrated()
        for (index, counting) in Self.countings.enumerated() { try add(id(index), countedBy: counting, into: queue) }
        for (index, weight) in Self.weights.enumerated() { try add(id(10 + index), weight: weight, into: queue) }
        #expect(throws: DatabaseError.self) { try add(id(20), countedBy: nil, into: queue) }
        #expect(throws: DatabaseError.self) { try add(id(21), countedBy: "time", into: queue) }
        #expect(throws: DatabaseError.self) { try add(id(22), weight: nil, into: queue) }
        #expect(throws: DatabaseError.self) { try add(id(23), weight: "total", into: queue) }
    }

    @Test func anEditTakesNoCountingOrWeightOrAnyOfTheirsAndRefusesAnother() throws {
        let queue = try migrated()
        try edit(into: queue)
        for counting in Self.countings { try edit("x-\(counting)", countedBy: counting, into: queue) }
        for weight in Self.weights { try edit("y-\(weight)", weight: weight, into: queue) }
        #expect(throws: DatabaseError.self) { try edit("z", countedBy: "Reps", into: queue) }
        #expect(throws: DatabaseError.self) { try edit("z", weight: "body", into: queue) }
    }

    /// The table's words are the app's: every equipment and muscle Swift knows, as the store writes it.
    @Test func bothTablesTakeEveryEquipmentAndMuscleTheAppKnows() throws {
        let queue = try migrated()
        for (index, equipment) in Equipment.allCases.enumerated() {
            try add(id(index), equipment: Store.stored(equipment), into: queue)
            try edit("e-\(index)", equipment: Store.stored(equipment), into: queue)
        }
        try queue.write { database in
            for muscle in Muscle.allCases {
                try database.execute(
                    sql: "INSERT INTO exercise_muscle (exercise_id, muscle) VALUES (?, ?)",
                    arguments: [id(0), Store.stored(muscle)])
                try database.execute(
                    sql: "INSERT INTO exercise_edit_muscle (exercise_id, muscle) VALUES ('e-0', ?)",
                    arguments: [Store.stored(muscle)])
            }
        }
        #expect(Equipment.allCases.count == 15)
        #expect(Muscle.allCases.count == 21)
        #expect(throws: DatabaseError.self) { try add(id(99), equipment: "smithMachine", into: queue) }
        #expect(throws: DatabaseError.self) { try edit("e-99", equipment: "Smith machine", into: queue) }
    }

    /// A timed exercise Ben adds moves by seconds, 5, 10 or 15, as an edit's already did.
    @Test func anAddedExerciseTakesTheFifteenSecondStep() throws {
        try add(step: 15, into: try migrated())
    }

    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        return queue
    }
}
