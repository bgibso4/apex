import Foundation
import GRDB
import Testing

@testable import Store

/// The `program_pause` table, which migration `v4` makes: what it takes, and each shape it refuses. Rows go in as
/// SQL, past the store's own statements, as a restore or a later writer could put them.
struct ProgramPauseTableTests {
    /// A pause the table accepts, of the run every test starts with. A test changes one value and expects the
    /// table to refuse the row.
    private struct Pause {
        var id = ProgramPauseTableTests.id(1)
        var runID = ProgramPauseTableTests.run
        var pausedOn = "2026-08-20"
        /// Nil for a pause not yet resumed.
        var resumedOn: String?
        var createdAt = "2026-08-20T14:03:27.123Z"
        var updatedAt = "2026-08-20T14:03:27.123Z"

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO program_pause (id, run_id, paused_on, resumed_on, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [id, runID, pausedOn, resumedOn, createdAt, updatedAt]
                )
            }
        }
    }

    /// The run the pauses are of.
    private static let run = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let badDays = ["", "Aug 20", "2026-8-20", "2026-08-20 ", "2026-08-20T00:00:00.000Z"]
    /// Instants the table must refuse: not UTC, not to the millisecond, or not in the one format.
    private static let badInstants = [
        "", "2026-08-20", "2026-08-20 14:03:27.123", "2026-08-20T14:03:27Z", "2026-08-20T14:03:27.123",
        "2026-08-20T14:03:27.123+02:00", "2026-08-20T14:03:27.123z", "2026-08-20T14:03:27.1234Z", "1787234607",
    ]

    @Test func theTableTakesAPauseNotYetResumed() throws {
        try Pause().insert(into: try migrated())
    }

    @Test func theTableTakesAPauseResumedLaterOrThatDay() throws {
        let queue = try migrated()

        try Pause(resumedOn: "2026-08-27").insert(into: queue)
        try Pause(id: Self.id(2), pausedOn: "2026-09-01", resumedOn: "2026-09-01").insert(into: queue)
    }

    @Test(arguments: [
        "", "1", "not-an-id", "0B5F8A52-3C1D-4E6F-9A7B-1C2D3E4F5A6B", "0b5f8a523c1d4e6f9a7b1c2d3e4f5a6b",
        "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6", "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b0",
        "{0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b}", "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6g",
    ])
    func theTableRefusesAnIdThatIsNotALowercaseUUID(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Pause(id: text).insert(into: queue) }
    }

    @Test func twoPausesCannotShareAnId() throws {
        let queue = try migrated()
        try Pause(resumedOn: "2026-08-27").insert(into: queue)

        // Both resumed, so the id is all the two rows cannot share.
        #expect(throws: DatabaseError.self) {
            try Pause(pausedOn: "2026-09-01", resumedOn: "2026-09-08").insert(into: queue)
        }
    }

    /// A pause is of a run: the table refuses one of a run it does not hold.
    @Test(arguments: ["", "pillars", "00000000-0000-4000-8000-000000000009"])
    func theTableRefusesAPauseOfARunThatIsNotThere(runID: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Pause(runID: runID).insert(into: queue) }
    }

    /// A run that has pauses cannot be taken from under them.
    @Test func aRunWithAPauseCannotBeDeleted() throws {
        let queue = try migrated()
        try Pause().insert(into: queue)

        #expect(throws: DatabaseError.self) {
            try queue.write { try $0.execute(sql: "DELETE FROM program_run") }
        }
    }

    @Test(arguments: badDays)
    func theTableRefusesABadDayOfPausing(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Pause(pausedOn: text).insert(into: queue) }
    }

    @Test func theTableRefusesAPauseWithNoDay() throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO program_pause (id, run_id, created_at, updated_at)
                        VALUES (?, ?, '2026-08-20T14:03:27.123Z', '2026-08-20T14:03:27.123Z')
                        """,
                    arguments: [Self.id(1), Self.run]
                )
            }
        }
    }

    @Test(arguments: badDays)
    func theTableRefusesABadDayOfResuming(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Pause(resumedOn: text).insert(into: queue) }
    }

    @Test func aPauseCannotBeResumedBeforeItBegan() throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Pause(resumedOn: "2026-08-19").insert(into: queue) }
    }

    @Test(arguments: badInstants)
    func theTableRefusesABadInstantOfCreation(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Pause(createdAt: text).insert(into: queue) }
    }

    @Test(arguments: badInstants)
    func theTableRefusesABadInstantOfChange(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Pause(updatedAt: text).insert(into: queue) }
    }

    @Test func aRowCannotHaveChangedBeforeItWasMade() throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) {
            try Pause(createdAt: "2026-08-20T14:03:27.123Z", updatedAt: "2026-08-20T14:03:27.122Z")
                .insert(into: queue)
        }
    }

    /// A run is in one pause at most: the table refuses a second not yet resumed. Pauses he came back from are as
    /// many as he took.
    @Test func aRunCannotHaveTwoPausesNotYetResumed() throws {
        let queue = try migrated()
        try Pause(resumedOn: "2026-08-27").insert(into: queue)
        try Pause(id: Self.id(2), pausedOn: "2026-09-01", resumedOn: "2026-09-08").insert(into: queue)
        try Pause(id: Self.id(3), pausedOn: "2026-09-20").insert(into: queue)

        #expect(throws: DatabaseError.self) { try Pause(id: Self.id(4), pausedOn: "2026-09-21").insert(into: queue) }
    }

    /// A run ended while paused keeps its pause as it was, so the next run can be paused too.
    @Test func twoRunsCanEachHaveAPauseNotYetResumed() throws {
        let queue = try migrated()
        try Pause().insert(into: queue)
        try queue.write { database in
            try database.execute(sql: "UPDATE program_run SET ended_on = '2026-08-25'")
            try database.execute(
                sql: """
                    INSERT INTO program_run (id, program_id, started_on, created_at, updated_at)
                    VALUES (?, 'summit', '2026-08-25', '2026-08-25T09:00:00.000Z', '2026-08-25T09:00:00.000Z')
                    """,
                arguments: [Self.id(8)]
            )
        }

        try Pause(id: Self.id(2), runID: Self.id(8), pausedOn: "2026-09-01").insert(into: queue)
    }

    /// `v4` adds a table and changes no row: a run and an est. 1RM made before it are as they were.
    @Test func v4LeavesWhatWasThere() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v3")
        try Self.insertRun(into: queue)
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO estimated_max (id, lift_id, pounds, created_at, updated_at)
                    VALUES (?, 'back-squat', 368, '2026-08-03T09:00:00.000Z', '2026-08-04T09:00:00.000Z')
                    """,
                arguments: [Self.id(7)]
            )
        }
        let before = try Self.everyRow(of: ["program_run", "estimated_max"], in: queue)

        try Migrations.migrator.migrate(queue, upTo: "v4")

        #expect(try Self.everyRow(of: ["program_run", "estimated_max"], in: queue) == before)
        #expect(before.count == 2)
        #expect(try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM program_pause") } == 0)
    }

    /// A well-formed id that ends in `number`.
    private static func id(_ number: Int) -> String {
        "00000000-0000-4000-8000-00000000000\(number)"
    }

    private static func insertRun(into queue: DatabaseQueue) throws {
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO program_run (id, program_id, started_on, created_at, updated_at)
                    VALUES (?, 'pillars', '2026-08-03', '2026-08-03T09:00:00.000Z', '2026-08-03T09:00:00.000Z')
                    """,
                arguments: [run]
            )
        }
    }

    /// Every row of `tables`, each as its columns' values in order.
    private static func everyRow(of tables: [String], in queue: DatabaseQueue) throws -> [[String]] {
        try queue.read { database in
            try tables.flatMap { table in
                try Row.fetchAll(database, sql: "SELECT * FROM \(table) ORDER BY id").map { row in
                    row.databaseValues.map(\.description)
                }
            }
        }
    }

    /// The newest schema, holding the run the pauses are of.
    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        try Self.insertRun(into: queue)
        return queue
    }
}
