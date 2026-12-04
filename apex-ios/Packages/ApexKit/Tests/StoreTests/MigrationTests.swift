import Foundation
import GRDB
import Testing

@testable import Store

/// How the schema is held still: `schema.sql` is the schema after every migration, and a migration that has
/// merged never changes. Each migration after `v1` adds a test here that builds the schema before it
/// (`migrate(_:upTo:)`), adds rows, migrates, and checks the rows.
struct MigrationTests {
    /// A row of `program_run` the table accepts. A test changes one value and expects the table to refuse it.
    private struct Run {
        var id = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
        var programID = "pillars"
        var startedOn = "2026-08-03"
        var createdAt = "2026-08-20T14:03:27.123Z"
        var updatedAt = "2026-08-20T14:03:27.123Z"
        /// Nil for a run that has not ended. The column is then left out, so the row also goes into `v1`'s table.
        var endedOn: String?

        func insert(into queue: DatabaseQueue) throws {
            var columns = ["id", "program_id", "started_on", "created_at", "updated_at"]
            var values: [String] = [id, programID, startedOn, createdAt, updatedAt]
            if let endedOn {
                columns.append("ended_on")
                values.append(endedOn)
            }
            let marks = values.map { _ in "?" }.joined(separator: ", ")
            try queue.write { database in
                try database.execute(
                    sql: "INSERT INTO program_run (\(columns.joined(separator: ", "))) VALUES (\(marks))",
                    arguments: StatementArguments(values)
                )
            }
        }
    }

    /// Instants the table must refuse: not UTC, not to the millisecond, or not in the one format.
    private static let badInstants = [
        "", "2026-08-20", "2026-08-20 14:03:27.123", "2026-08-20T14:03:27Z", "2026-08-20T14:03:27.123",
        "2026-08-20T14:03:27.123+02:00", "2026-08-20T14:03:27.123z", "2026-08-20T14:03:27.1234Z", "1787234607",
    ]

    @Test func theSchemaIsTheCommittedOne() throws {
        let statements = try migrated().read { database in
            try String.fetchAll(
                database,
                sql: """
                    SELECT sql FROM sqlite_master
                    WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%' AND name NOT LIKE 'grdb_%'
                    ORDER BY name
                    """
            )
        }

        let committed = try String(
            contentsOf: URL(filePath: #filePath).deletingLastPathComponent().appending(path: "schema.sql"),
            encoding: .utf8
        )
        #expect(statements.map { $0 + ";\n" }.joined(separator: "\n") == committed)
    }

    @Test func theTableTakesARowInEveryShapeItAsksFor() throws {
        try Run().insert(into: try migrated())
    }

    @Test(arguments: [
        "", "1", "not-an-id", "0B5F8A52-3C1D-4E6F-9A7B-1C2D3E4F5A6B", "0b5f8a523c1d4e6f9a7b1c2d3e4f5a6b",
        "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6", "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b0",
        "{0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b}",
        "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6g",
    ])
    func theTableRefusesAnIdThatIsNotALowercaseUUID(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Run(id: text).insert(into: queue) }
    }

    @Test func twoRowsCannotShareAnId() throws {
        let queue = try migrated()
        try Run().insert(into: queue)

        // Ended, so the id is all the two rows cannot share.
        #expect(throws: DatabaseError.self) {
            try Run(startedOn: "2026-09-07", endedOn: "2026-09-30").insert(into: queue)
        }
    }

    @Test func theTableRefusesAnEmptyProgram() throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Run(programID: "").insert(into: queue) }
    }

    @Test(arguments: ["", "Aug 3", "2026-8-3", "2026-08-03 ", "2026-08-03T00:00:00.000Z"])
    func theTableRefusesABadDay(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Run(startedOn: text).insert(into: queue) }
    }

    @Test(arguments: badInstants)
    func theTableRefusesABadInstantOfCreation(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Run(createdAt: text).insert(into: queue) }
    }

    @Test(arguments: badInstants)
    func theTableRefusesABadInstantOfChange(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Run(updatedAt: text).insert(into: queue) }
    }

    @Test func aRowCannotHaveChangedBeforeItWasMade() throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) {
            try Run(createdAt: "2026-08-20T14:03:27.123Z", updatedAt: "2026-08-20T14:03:27.122Z").insert(into: queue)
        }
    }

    @Test(arguments: ["", "Aug 3", "2026-8-3", "2026-08-03 ", "2026-08-03T00:00:00.000Z"])
    func theTableRefusesABadDayOfEnding(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Run(endedOn: text).insert(into: queue) }
    }

    /// The run the app is on is the one that has not ended, so the table holds one such row at most.
    @Test func twoRunsCannotBothBeCurrent() throws {
        let queue = try migrated()
        try Run().insert(into: queue)

        #expect(throws: DatabaseError.self) { try Run(id: Self.id(2)).insert(into: queue) }
        try Run(id: Self.id(3), endedOn: "2026-08-20").insert(into: queue)
        try Run(id: Self.id(4), endedOn: "2026-08-20").insert(into: queue)
    }

    /// `v1` called the run made last the current one, and no run could end. `v2` ends every other run on the day
    /// the run made after it began. The third and fourth are made in the same millisecond, where `v1` took the
    /// greater id; the rows go in out of order, so the order they went in is never the answer.
    @Test func v2EndsEveryRunButTheOneV1CalledCurrent() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v1")
        let made = [
            (1, "2026-08-03", "2026-08-03T09:00:00.000Z"), (2, "2026-09-07", "2026-08-03T10:00:00.000Z"),
            (3, "2026-10-05", "2026-08-03T11:00:00.000Z"), (4, "2026-10-12", "2026-08-03T11:00:00.000Z"),
        ]
        for index in [3, 1, 0, 2] {
            let (number, startedOn, instant) = made[index]
            try Run(id: Self.id(number), startedOn: startedOn, createdAt: instant, updatedAt: instant)
                .insert(into: queue)
        }

        try Migrations.migrator.migrate(queue, upTo: "v2")

        let rows = try queue.read { database in
            try Row.fetchAll(database, sql: "SELECT ended_on, created_at, updated_at FROM program_run ORDER BY id")
        }
        #expect(rows.map { $0["ended_on"] as String? } == ["2026-09-07", "2026-10-05", "2026-10-12", nil])
        // A migration is not a change Ben made: no row says it changed.
        #expect(rows.allSatisfy { ($0["updated_at"] as String) == ($0["created_at"] as String) })
    }

    @Test func v2LeavesASingleRunCurrent() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v1")
        try Run().insert(into: queue)

        try Migrations.migrator.migrate(queue, upTo: "v2")

        let ended = try queue.read { try String?.fetchAll($0, sql: "SELECT ended_on FROM program_run") }
        #expect(ended == [nil])
    }

    @Test func aDatabaseFromANewerBuildIsRefusedAndLeftAlone() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        _ = try Store(.file(folder.database))
        var newer = Migrations.migrator
        newer.registerMigration("v999") { database in
            try database.execute(sql: "CREATE TABLE later (id TEXT PRIMARY KEY NOT NULL) STRICT")
        }
        try newer.migrate(try DatabaseQueue(path: folder.database.path))

        #expect(throws: StoreError.newerSchema) { try Store(.file(folder.database)) }

        let applied = try DatabaseQueue(path: folder.database.path).read { database in
            try String.fetchAll(database, sql: "SELECT identifier FROM grdb_migrations ORDER BY identifier")
        }
        // In the order of their names as text: "v10" sorts after "v1".
        #expect(
            applied == [
                "v1", "v10", "v11", "v12", "v13", "v14", "v15", "v16", "v17", "v18", "v19", "v2", "v20", "v21", "v22",
                "v3", "v4", "v5", "v6", "v7", "v8", "v9", "v999",
            ])
    }

    /// A well-formed id that ends in `number`.
    private static func id(_ number: Int) -> String {
        "00000000-0000-4000-8000-00000000000\(number)"
    }

    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        return queue
    }
}
