import Foundation
import GRDB
import Testing

@testable import Store

/// The `program_week_start` table, which migration `v5` makes: what it takes, and each shape it refuses. Rows go
/// in as SQL, past the store's own statements, as a restore or a later writer could put them.
struct ProgramWeekStartTableTests {
    /// A choice the table accepts, of the run every test starts with. A test changes one value and expects the
    /// table to refuse the row.
    private struct Choice {
        var id = ProgramWeekStartTableTests.id(1)
        var runID = ProgramWeekStartTableTests.run
        var weekday = "wednesday"
        var chosenOn = "2026-08-20"
        var createdAt = "2026-08-20T14:03:27.123Z"
        var updatedAt = "2026-08-20T14:03:27.123Z"

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO program_week_start (id, run_id, weekday, chosen_on, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [id, runID, weekday, chosenOn, createdAt, updatedAt]
                )
            }
        }
    }

    /// The run the choices are of.
    private static let run = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    /// Instants the table must refuse: not UTC, not to the millisecond, or not in the one format.
    private static let badInstants = [
        "", "2026-08-20", "2026-08-20 14:03:27.123", "2026-08-20T14:03:27Z", "2026-08-20T14:03:27.123",
        "2026-08-20T14:03:27.123+02:00", "2026-08-20T14:03:27.123z", "2026-08-20T14:03:27.1234Z", "1787234607",
    ]

    @Test(arguments: ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"])
    func theTableTakesEveryDayOfTheWeek(weekday: String) throws {
        try Choice(weekday: weekday).insert(into: try migrated())
    }

    @Test func theTableTakesAChoiceOnEachOfSeveralDays() throws {
        let queue = try migrated()

        try Choice().insert(into: queue)
        try Choice(id: Self.id(2), weekday: "friday", chosenOn: "2026-09-03").insert(into: queue)
    }

    @Test(arguments: ["", "Wednesday", "WEDNESDAY", "wed", "wednesday ", "3", "someday"])
    func theTableRefusesWhatIsNotADayOfTheWeekInLowercase(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Choice(weekday: text).insert(into: queue) }
    }

    @Test(arguments: [
        "", "1", "not-an-id", "0B5F8A52-3C1D-4E6F-9A7B-1C2D3E4F5A6B", "0b5f8a523c1d4e6f9a7b1c2d3e4f5a6b",
        "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6", "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b0",
        "{0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b}", "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6g",
    ])
    func theTableRefusesAnIdThatIsNotALowercaseUUID(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Choice(id: text).insert(into: queue) }
    }

    @Test func twoChoicesCannotShareAnId() throws {
        let queue = try migrated()
        try Choice().insert(into: queue)

        // Another day, so the id is all the two rows cannot share.
        #expect(throws: DatabaseError.self) { try Choice(chosenOn: "2026-09-03").insert(into: queue) }
    }

    /// A choice is of a run: the table refuses one of a run it does not hold.
    @Test(arguments: ["", "pillars", "00000000-0000-4000-8000-000000000009"])
    func theTableRefusesAChoiceOfARunThatIsNotThere(runID: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Choice(runID: runID).insert(into: queue) }
    }

    /// A run that has a choice cannot be taken from under it.
    @Test func aRunWithAChoiceCannotBeDeleted() throws {
        let queue = try migrated()
        try Choice().insert(into: queue)

        #expect(throws: DatabaseError.self) {
            try queue.write { try $0.execute(sql: "DELETE FROM program_run") }
        }
    }

    @Test(arguments: ["", "Aug 20", "2026-8-20", "2026-08-20 ", "2026-08-20T00:00:00.000Z"])
    func theTableRefusesABadDayOfChoosing(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Choice(chosenOn: text).insert(into: queue) }
    }

    @Test(arguments: ["weekday", "chosen_on"])
    func theTableRefusesAChoiceWithoutItsDayOfTheWeekOrItsDay(missing: String) throws {
        let queue = try migrated()
        let kept = missing == "weekday" ? "chosen_on" : "weekday"
        let value = missing == "weekday" ? "2026-08-20" : "wednesday"

        #expect(throws: DatabaseError.self) {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO program_week_start (id, run_id, \(kept), created_at, updated_at)
                        VALUES (?, ?, ?, '2026-08-20T14:03:27.123Z', '2026-08-20T14:03:27.123Z')
                        """,
                    arguments: [Self.id(1), Self.run, value]
                )
            }
        }
    }

    @Test(arguments: badInstants)
    func theTableRefusesABadInstantOfCreation(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Choice(createdAt: text).insert(into: queue) }
    }

    @Test(arguments: badInstants)
    func theTableRefusesABadInstantOfChange(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Choice(updatedAt: text).insert(into: queue) }
    }

    @Test func aRowCannotHaveChangedBeforeItWasMade() throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) {
            try Choice(createdAt: "2026-08-20T14:03:27.123Z", updatedAt: "2026-08-20T14:03:27.122Z")
                .insert(into: queue)
        }
    }

    /// A day has one choice: the table refuses a second for one run.
    @Test func aRunCannotHaveTwoChoicesOnOneDay() throws {
        let queue = try migrated()
        try Choice().insert(into: queue)

        #expect(throws: DatabaseError.self) { try Choice(id: Self.id(2), weekday: "friday").insert(into: queue) }
    }

    @Test func twoRunsCanEachHaveAChoiceOnOneDay() throws {
        let queue = try migrated()
        try Choice().insert(into: queue)
        try queue.write { database in
            try database.execute(sql: "UPDATE program_run SET ended_on = '2026-08-20'")
            try database.execute(
                sql: """
                    INSERT INTO program_run (id, program_id, started_on, created_at, updated_at)
                    VALUES (?, 'summit', '2026-08-20', '2026-08-20T09:00:00.000Z', '2026-08-20T09:00:00.000Z')
                    """,
                arguments: [Self.id(8)]
            )
        }

        try Choice(id: Self.id(2), runID: Self.id(8)).insert(into: queue)
    }

    /// `v5` adds a table and changes no row: a run, a pause and an est. 1RM made before it are as they were.
    @Test func v5LeavesWhatWasThere() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v4")
        try Self.insertRun(into: queue)
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO estimated_max (id, lift_id, pounds, created_at, updated_at)
                    VALUES (?, 'back-squat', 368, '2026-08-03T09:00:00.000Z', '2026-08-04T09:00:00.000Z')
                    """,
                arguments: [Self.id(7)]
            )
            try database.execute(
                sql: """
                    INSERT INTO program_pause (id, run_id, paused_on, resumed_on, created_at, updated_at)
                    VALUES (?, ?, '2026-08-10', '2026-08-12', '2026-08-10T09:00:00.000Z', '2026-08-12T09:00:00.000Z')
                    """,
                arguments: [Self.id(6), Self.run]
            )
        }
        let tables = ["program_run", "estimated_max", "program_pause"]
        let before = try Self.everyRow(of: tables, in: queue)

        try Migrations.migrator.migrate(queue, upTo: "v5")

        #expect(try Self.everyRow(of: tables, in: queue) == before)
        #expect(before.count == 3)
        #expect(try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM program_week_start") } == 0)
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

    /// The newest schema, holding the run the choices are of.
    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        try Self.insertRun(into: queue)
        return queue
    }
}
