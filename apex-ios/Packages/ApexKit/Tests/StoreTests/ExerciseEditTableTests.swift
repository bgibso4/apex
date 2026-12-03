import Foundation
import GRDB
import Testing

@testable import Store

/// The tables migration `v16` makes: `exercise_edit` (a built-in exercise as Ben edited it), its muscles, and
/// `exercise_link` (Resources). What they take, and each shape they refuse. Rows go in as SQL, past the store's own
/// statements, as a restore or a later writer could.
struct ExerciseEditTableTests {
    private static let id = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let moment = "2026-08-20T14:03:27.123Z"

    private func edit(
        _ exerciseID: String = "back-squat",
        name: String = "Back Squat",
        liftType: String = "automatic",
        step: Double = 5,
        note: String? = nil,
        updatedAt: String = moment,
        into queue: DatabaseQueue
    ) throws {
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO exercise_edit (exercise_id, name, equipment, lift_type, progression_step, note,
                        created_at, updated_at)
                    VALUES (?, ?, 'barbell', ?, ?, ?, ?, ?)
                    """,
                arguments: [exerciseID, name, liftType, step, note, Self.moment, updatedAt])
        }
    }

    private func link(
        _ id: String = id,
        exerciseID: String = "back-squat",
        address: String = "https://a.com",
        title: String = "a.com",
        into queue: DatabaseQueue
    ) throws {
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO exercise_link (id, exercise_id, address, title, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    """,
                arguments: [id, exerciseID, address, title, Self.moment, Self.moment])
        }
    }

    @Test func anEditTakesEveryShapeItAsksForAndRefusesTheRest() throws {
        let queue = try migrated()
        try edit(Self.id, step: 15, into: queue)
        #expect(throws: DatabaseError.self) { try edit("Back Squat", into: queue) }
        #expect(throws: DatabaseError.self) { try edit("front-squat", name: " ", into: queue) }
        #expect(throws: DatabaseError.self) { try edit("front-squat", liftType: "main", into: queue) }
        #expect(throws: DatabaseError.self) { try edit("front-squat", step: 7.5, into: queue) }
        #expect(throws: DatabaseError.self) { try edit("front-squat", note: "  ", into: queue) }
        #expect(throws: DatabaseError.self) {
            try edit("front-squat", updatedAt: "2026-08-20T14:03:27.122Z", into: queue)
        }
        try edit("back-squat", into: queue)
        #expect(throws: DatabaseError.self) { try edit("back-squat", into: queue) }
    }

    @Test func anEditsMusclesGoWithIt() throws {
        let queue = try migrated()
        try edit(into: queue)
        try queue.write { database in
            try database.execute(sql: "INSERT INTO exercise_edit_muscle VALUES ('back-squat', 'quads')")
            #expect(throws: DatabaseError.self) {
                try database.execute(sql: "INSERT INTO exercise_edit_muscle VALUES ('back-squat', 'legs')")
            }
            #expect(throws: DatabaseError.self) {
                try database.execute(sql: "INSERT INTO exercise_edit_muscle VALUES ('bench-press', 'chest')")
            }
            try database.execute(sql: "DELETE FROM exercise_edit")
            #expect(try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM exercise_edit_muscle") == 0)
        }
    }

    @Test func aLinkTakesEveryShapeItAsksForAndRefusesTheRest() throws {
        let queue = try migrated()
        try link(into: queue)
        try link("1b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b", exerciseID: Self.id, into: queue)
        #expect(throws: DatabaseError.self) { try link("not-an-id", into: queue) }
        #expect(throws: DatabaseError.self) {
            try link("2b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b", exerciseID: "Back Squat", into: queue)
        }
        #expect(throws: DatabaseError.self) {
            try link("3b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b", address: " ", into: queue)
        }
        #expect(throws: DatabaseError.self) {
            try link("4b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b", title: "", into: queue)
        }
    }

    @Test func migratingKeepsWhatWasThereAndStartsWithNoEditOrLink() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v14")
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO exercise_archive (exercise_id, archived_on, created_at, updated_at)
                    VALUES ('back-squat', '2026-07-02', ?, ?)
                    """,
                arguments: [Self.moment, Self.moment])
        }
        try Migrations.migrator.migrate(queue)
        let counts = try queue.read { database in
            try ["exercise_archive", "exercise_edit", "exercise_edit_muscle", "exercise_link"].map {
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
