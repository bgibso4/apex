import Foundation
import GRDB
import Testing

@testable import Store

/// The table migration `v19` makes, `logged_run`: a run Ben logged by hand. What it takes, and each shape it
/// refuses. Rows go in as SQL, past the store's own statements, as a restore or a later writer could.
struct LoggedRunTableTests {
    private static let moment = "2026-08-20T14:03:27.123Z"

    /// A row the table accepts. A test changes one value and expects the table to refuse it.
    private struct Run {
        var id = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
        var ranOn = "2026-08-18"
        var meters: Double = 5_471.77
        var seconds = 1_920
        var place = "treadmill"
        var intervals = 0
        var painDuring: Int? = 2
        var painAfter: Int? = 3
        var rpe: Int? = 7
        var note: String? = "Felt good. New shoes."
        var createdAt = LoggedRunTableTests.moment
        var updatedAt = LoggedRunTableTests.moment

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO logged_run (
                            id, ran_on, meters, seconds, place, intervals, pain_during, pain_after, rpe, note,
                            created_at, updated_at
                        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [
                        id, ranOn, meters, seconds, place, intervals, painDuring, painAfter, rpe, note, createdAt,
                        updatedAt,
                    ])
            }
        }
    }

    @Test func theTableTakesARunWithEverything() throws {
        try Run().insert(into: try migrated())
    }

    @Test func theTableTakesARunWithOnlyItsDistanceAndTime() throws {
        try Run(place: "outside", intervals: 1, painDuring: nil, painAfter: nil, rpe: nil, note: nil)
            .insert(into: try migrated())
    }

    @Test(arguments: [0.0, -1.0])
    func aRunHasADistance(meters: Double) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Run(meters: meters).insert(into: queue) }
    }

    @Test(arguments: [0, -1])
    func aRunHasATime(seconds: Int) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Run(seconds: seconds).insert(into: queue) }
    }

    @Test(arguments: ["", "Treadmill", "track"])
    func aPlaceIsTreadmillOrOutside(place: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Run(place: place).insert(into: queue) }
    }

    @Test func intervalsAreYesOrNo() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Run(intervals: 2).insert(into: queue) }
    }

    @Test(arguments: [-1, 11])
    func aPainIsFrom0To10(pain: Int) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Run(painDuring: pain).insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Run(painAfter: pain).insert(into: queue) }
    }

    @Test(arguments: [5, 11])
    func anRPEIsFrom6To10(rpe: Int) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Run(rpe: rpe).insert(into: queue) }
    }

    @Test(arguments: ["", "   "])
    func aNoteIsNeverOnlySpaces(note: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Run(note: note).insert(into: queue) }
    }

    @Test(arguments: ["", "2026-8-18", "2026-08-18T00:00:00.000Z"])
    func aBadDayIsRefused(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Run(ranOn: text).insert(into: queue) }
    }

    @Test func aRowHasAnIdAndCannotChangeBeforeItWasMade() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Run(id: "not-an-id").insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Run(updatedAt: "2026-08-20T14:03:27.122Z").insert(into: queue) }
    }

    @Test func twoRowsCannotShareAnId() throws {
        let queue = try migrated()
        try Run().insert(into: queue)
        #expect(throws: DatabaseError.self) { try Run(ranOn: "2026-08-15").insert(into: queue) }
    }

    /// `v19` makes its own table from `v18`'s schema, and keeps what was there.
    @Test func v19FollowsV18AndKeepsWhatItHeld() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v18")
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO setting (id, name, value, created_at, updated_at)
                    VALUES ('00000000-0000-4000-8000-000000000002', 'distance', 'km', ?, ?)
                    """,
                arguments: [Self.moment, Self.moment])
        }
        try Migrations.migrator.migrate(queue, upTo: "v19")

        #expect(try queue.read { try String.fetchOne($0, sql: "SELECT value FROM setting") } == "km")
        try Run().insert(into: queue)
    }

    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        return queue
    }
}
