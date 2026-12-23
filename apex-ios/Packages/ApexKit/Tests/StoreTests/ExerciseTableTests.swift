import Foundation
import GRDB
import Testing

@testable import Store

/// The tables migration `v14` makes, as `v29` rebuilt them (what `v29` added: `ExerciseCatalogueTableTests`):
/// `exercise` (one Ben added), `exercise_muscle` (what it trains) and `exercise_archive` (the day an exercise was
/// archived). What they take, and each shape they refuse. Rows go in as SQL, past the store's own statements, as a
/// restore or a later writer could.
struct ExerciseTableTests {
    private static let id = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let moment = "2026-08-20T14:03:27.123Z"

    private struct Row {
        var id = ExerciseTableTests.id
        var name = "Pec Deck"
        var equipment: String? = "machine"
        var countedBy = "reps"
        var weight = "whole"
        var liftType = "automatic"
        var step = 5.0
        var note: String?
        var createdAt = ExerciseTableTests.moment
        var updatedAt = ExerciseTableTests.moment

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO exercise (id, name, equipment, counted_by, weight, lift_type, progression_step,
                            note, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [id, name, equipment, countedBy, weight, liftType, step, note, createdAt, updatedAt])
            }
        }
    }

    private func insert(sql: String, _ arguments: StatementArguments, into queue: DatabaseQueue) throws {
        try queue.write { try $0.execute(sql: sql, arguments: arguments) }
    }

    private func muscle(_ muscle: String, of id: String = Self.id, into queue: DatabaseQueue) throws {
        try insert(sql: "INSERT INTO exercise_muscle (exercise_id, muscle) VALUES (?, ?)", [id, muscle], into: queue)
    }

    private func archive(_ id: String, on day: String, into queue: DatabaseQueue) throws {
        try insert(
            sql: """
                INSERT INTO exercise_archive (exercise_id, archived_on, created_at, updated_at) VALUES (?, ?, ?, ?)
                """,
            [id, day, Self.moment, Self.moment],
            into: queue)
    }

    @Test func theTablesTakeAnExerciseItsMusclesAndAnArchive() throws {
        let queue = try migrated()
        try Row(equipment: nil, note: "Seat at 4").insert(into: queue)
        try muscle("chest", into: queue)
        try muscle("front-delts", into: queue)
        try archive(Self.id, on: "2026-07-02", into: queue)
        try archive("back-squat", on: "2026-07-02", into: queue)
    }

    @Test(arguments: ["pec-deck", "0B5F8A52-3C1D-4E6F-9A7B-1C2D3E4F5A6B", ""])
    func anIdThatIsNotAUUIDIsRefused(id: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Row(id: id).insert(into: queue) }
    }

    @Test(arguments: ["", "   "])
    func aNameOfOnlySpacesIsRefused(name: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Row(name: name).insert(into: queue) }
    }

    @Test func anEquipmentOutsideTheListIsRefused() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Row(equipment: "Machine").insert(into: queue) }
    }

    @Test func aLiftTypeOutsideTheListIsRefused() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Row(liftType: "main").insert(into: queue) }
    }

    @Test(arguments: [0, 2, 7.5, 20])
    func aStepOutsideTheListIsRefused(step: Double) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Row(step: step).insert(into: queue) }
    }

    @Test func aNoteOfOnlySpacesIsRefused() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Row(note: "  ").insert(into: queue) }
    }

    @Test func aRowCannotChangeBeforeItWasMade() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) {
            try Row(updatedAt: "2026-08-20T14:03:27.122Z").insert(into: queue)
        }
    }

    @Test func aMuscleOutsideTheListOrOfNoExerciseIsRefused() throws {
        let queue = try migrated()
        try Row().insert(into: queue)
        #expect(throws: DatabaseError.self) { try muscle("Chest", into: queue) }
        #expect(throws: DatabaseError.self) {
            try muscle("chest", of: "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6c", into: queue)
        }
        try muscle("chest", into: queue)
        #expect(throws: DatabaseError.self) { try muscle("chest", into: queue) }
    }

    @Test func anExerciseIsArchivedOnceOnADay() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try archive("back-squat", on: "2026-07-02T00:00", into: queue) }
        #expect(throws: DatabaseError.self) { try archive("Back Squat", on: "2026-07-02", into: queue) }
        try archive("back-squat", on: "2026-07-02", into: queue)
        #expect(throws: DatabaseError.self) { try archive("back-squat", on: "2026-07-03", into: queue) }
    }

    @Test func migratingKeepsWhatWasThereAndStartsWithNothingAddedOrArchived() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v13")
        try insert(
            sql: """
                INSERT INTO estimated_max (id, lift_id, pounds, created_at, updated_at)
                VALUES (?, 'back-squat', 300, ?, ?)
                """,
            [Self.id, Self.moment, Self.moment],
            into: queue)
        try Migrations.migrator.migrate(queue)
        let counts = try queue.read { database in
            try ["estimated_max", "exercise", "exercise_muscle", "exercise_archive"].map {
                try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM \($0)") ?? -1
            }
        }
        #expect(counts == [1, 0, 0, 0])
    }

    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        return queue
    }
}
