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

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO program_run (id, program_id, started_on, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?)
                        """,
                    arguments: [id, programID, startedOn, createdAt, updatedAt]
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

        #expect(throws: DatabaseError.self) { try Run(startedOn: "2026-09-07").insert(into: queue) }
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
        #expect(applied == ["v1", "v999"])
    }

    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        return queue
    }
}
