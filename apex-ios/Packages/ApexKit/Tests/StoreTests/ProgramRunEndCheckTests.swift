import Foundation
import GRDB
import Testing

@testable import Store

/// Migration `v13`: a run's last day is never before its first, now held by the table as well as by the store's
/// write (AGENTS.md, "Data": the first other writer of `ended_on`, bringing the old records over, adds the check).
struct ProgramRunEndCheckTests {
    private static let made = "2026-08-20T14:03:27.123Z"
    private static let run = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let other = "00000000-0000-4000-8000-000000000002"
    private static let open = "00000000-0000-4000-8000-000000000005"

    private static func insertRun(_ id: String, endedOn: String?, into database: Database) throws {
        try database.execute(
            sql: """
                INSERT INTO program_run (id, program_id, started_on, ended_on, created_at, updated_at)
                VALUES (?, 'pillars', '2026-08-02', ?, ?, ?)
                """,
            arguments: [id, endedOn, made, made])
    }

    @Test func runsComeThroughAndARunEndedBeforeItsFirstDayEndsOnIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v12")
        try queue.write { database in
            try Self.insertRun(Self.run, endedOn: "2026-08-20", into: database)
            try Self.insertRun(Self.other, endedOn: "2026-08-01", into: database)
            try Self.insertRun(Self.open, endedOn: nil, into: database)
            try database.execute(
                sql: """
                    INSERT INTO program_pause (id, run_id, paused_on, created_at, updated_at)
                    VALUES ('00000000-0000-4000-8000-000000000004', ?, '2026-08-10', ?, ?)
                    """,
                arguments: [Self.open, Self.made, Self.made])
            try database.execute(
                sql: """
                    INSERT INTO workout (id, run_id, week, session_id, started_at, started_zone, created_at,
                        updated_at)
                    VALUES ('00000000-0000-4000-8000-000000000003', ?, 1, 'a', ?, 'UTC', ?, ?)
                    """,
                arguments: [Self.run, Self.made, Self.made, Self.made])
        }

        try Migrations.migrator.migrate(queue)

        let ends = try queue.read {
            try Row.fetchAll($0, sql: "SELECT id, ended_on FROM program_run ORDER BY id").map {
                [$0["id"] as String, $0["ended_on"] as String? ?? "open"]
            }
        }
        #expect(ends == [[Self.other, "2026-08-02"], [Self.open, "open"], [Self.run, "2026-08-20"]])
        #expect(try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM workout") } == 1)
        #expect(try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM program_pause") } == 1)
        #expect(try queue.read { try Row.fetchAll($0, sql: "PRAGMA foreign_key_check") }.isEmpty)
        // The rebuilt table keeps its index: a second run that has not ended is refused.
        #expect(throws: DatabaseError.self) {
            try queue.write { try Self.insertRun("00000000-0000-4000-8000-000000000006", endedOn: nil, into: $0) }
        }
    }

    @Test func theTableRefusesARunThatEndsBeforeItStarts() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)

        #expect(throws: DatabaseError.self) {
            try queue.write { try Self.insertRun(Self.run, endedOn: "2026-08-01", into: $0) }
        }
        try queue.write { try Self.insertRun(Self.run, endedOn: "2026-08-02", into: $0) }
    }
}
