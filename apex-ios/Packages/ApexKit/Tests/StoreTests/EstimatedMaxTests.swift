import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// The `estimated_max` table (migration `v3`): what it refuses, and the store's statements over it.
struct EstimatedMaxTests {
    /// A row the table accepts. A test changes one value and expects the table to refuse it.
    private struct Max {
        var id = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
        var liftID = "back-squat"
        var pounds: any DatabaseValueConvertible = 368.0
        var createdAt = "2026-08-20T14:03:27.123Z"
        var updatedAt = "2026-08-20T14:03:27.123Z"

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql:
                        "INSERT INTO estimated_max (id, lift_id, pounds, created_at, updated_at) VALUES (?, ?, ?, ?, ?)",
                    arguments: [id, liftID, pounds, createdAt, updatedAt]
                )
            }
        }
    }

    private static let otherID = "00000000-0000-4000-8000-000000000002"

    @Test func theTableTakesARowInEveryShapeItAsksFor() throws {
        try Max().insert(into: try migrated())
    }

    @Test(arguments: ["", "not-an-id", "0B5F8A52-3C1D-4E6F-9A7B-1C2D3E4F5A6B", "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6"])
    func theTableRefusesAnIdThatIsNotALowercaseUUID(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Max(id: text).insert(into: queue) }
    }

    @Test func theTableRefusesAnEmptyLift() throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Max(liftID: "").insert(into: queue) }
    }

    /// A lift has one spelling: lowercase letters, digits and hyphens. Another spelling of a lift would read as
    /// a lift with no est. 1RM.
    @Test(arguments: ["Back-Squat", "back squat", "back_squat", "café", " "])
    func theTableRefusesALiftThatIsNotLowercaseWithHyphens(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Max(liftID: text).insert(into: queue) }
    }

    /// One est. 1RM per lift: the lift's row is changed, never joined by another.
    @Test func aLiftHasOneRow() throws {
        let queue = try migrated()
        try Max().insert(into: queue)

        #expect(throws: DatabaseError.self) { try Max(id: Self.otherID).insert(into: queue) }
        try Max(id: Self.otherID, liftID: "bench-press").insert(into: queue)
    }

    /// A weight the arithmetic cannot use: nothing, less than nothing, more than any bar holds, or no number.
    /// Infinity reaches SQLite as `9e999`; a value that is not a number is stored as NULL.
    @Test(arguments: [0, -5, 10000, Double.infinity, Double.nan])
    func theTableRefusesAWeightNoBarHolds(pounds: Double) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Max(pounds: pounds).insert(into: queue) }
    }

    /// The table is strict: text is not a weight.
    @Test func theTableRefusesAWeightThatIsText() throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Max(pounds: "heavy").insert(into: queue) }
    }

    @Test(arguments: ["", "2026-08-20", "2026-08-20T14:03:27Z", "2026-08-20T14:03:27.123+02:00"])
    func theTableRefusesABadInstant(text: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Max(createdAt: text).insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Max(updatedAt: text).insert(into: queue) }
    }

    @Test func aRowCannotHaveChangedBeforeItWasMade() throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) {
            try Max(createdAt: "2026-08-20T14:03:27.123Z", updatedAt: "2026-08-20T14:03:27.122Z").insert(into: queue)
        }
    }

    /// `v3` adds a table and touches nothing else: a run made before it is as it was.
    @Test func v3LeavesTheRunsAsTheyWere() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v2")
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO program_run (id, program_id, started_on, created_at, updated_at)
                    VALUES ('\(Self.otherID)', 'pillars', '2026-08-03', '2026-08-03T09:00:00.000Z',
                        '2026-08-03T09:00:00.000Z')
                    """)
        }
        let before = try queue.read { try Row.fetchAll($0, sql: "SELECT * FROM program_run") }

        try Migrations.migrator.migrate(queue, upTo: "v3")

        #expect(try queue.read { try Row.fetchAll($0, sql: "SELECT * FROM program_run") } == before)
        #expect(try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM estimated_max") } == 0)
    }

    @Test func aNewStoreHasNoMax() throws {
        #expect(try Store(.inMemory).estimatedMaxes() == [:])
    }

    @Test func aMaxThatIsSetIsReadBackByItsLift() throws {
        let store = try Store(.inMemory)

        try store.setEstimatedMax(368, for: "back-squat")
        try store.setEstimatedMax(254.5, for: "bench-press")

        #expect(try store.estimatedMaxes() == ["back-squat": 368, "bench-press": 254.5])
    }

    /// Setting a lift's max again changes its one row: the id and the instant it was made stay, the change moves.
    @Test func settingAMaxAgainChangesItsOneRow() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let clock = try Clock(["2026-08-03T09:00:00.000Z", "2026-08-20T10:00:00.000Z"])
        let store = try Store(.file(folder.database), now: clock.now)

        try store.setEstimatedMax(368, for: "back-squat")
        let made = try rows(in: folder)
        try store.setEstimatedMax(375, for: "back-squat")

        let rows = try rows(in: folder)
        #expect(rows.count == 1)
        #expect(rows.map { $0["pounds"] as Double } == [375])
        #expect(rows.map { $0["id"] as String } == made.map { $0["id"] as String })
        #expect(rows.map { $0["created_at"] as String } == ["2026-08-03T09:00:00.000Z"])
        #expect(rows.map { $0["updated_at"] as String } == ["2026-08-20T10:00:00.000Z"])
        #expect(try store.estimatedMaxes() == ["back-squat": 375])
    }

    /// A phone whose clock was ahead when the row was made: the change is never written before the making.
    @Test func aChangedMaxIsNeverBeforeItsMaking() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let clock = try Clock(["2026-08-03T10:00:00.000Z", "2026-08-03T09:00:00.000Z"])
        let store = try Store(.file(folder.database), now: clock.now)

        try store.setEstimatedMax(368, for: "back-squat")
        try store.setEstimatedMax(375, for: "back-squat")

        let rows = try rows(in: folder)
        #expect(rows.map { $0["pounds"] as Double } == [375])
        #expect(rows.map { $0["updated_at"] as String } == ["2026-08-03T10:00:00.000Z"])
    }

    /// A lift's stated est. 1RM comes with when it was last stated, for Exercise detail's "set by hand".
    @Test func aStatedMaxComesWithWhenItWasLastStated() throws {
        let clock = try Clock(["2026-08-03T09:00:00.000Z", "2026-08-20T10:00:00.000Z"])
        let store = try Store(.inMemory, now: clock.now)
        #expect(try store.statedMax(of: "back-squat") == nil)

        try store.setEstimatedMax(368, for: "back-squat")
        try store.setEstimatedMax(320, for: "back-squat")

        let stated = try #require(try store.statedMax(of: "back-squat"))
        #expect(stated.pounds == 320)
        #expect(stated.stated == Date(timeIntervalSince1970: 1_787_220_000))
        #expect(try store.statedMax(of: "bench-press") == nil)
    }

    @Test func aMaxTheTableRefusesIsAnErrorAndChangesNothing() throws {
        let store = try Store(.inMemory)
        try store.setEstimatedMax(368, for: "back-squat")

        #expect(throws: (any Error).self) { try store.setEstimatedMax(0, for: "back-squat") }

        #expect(try store.estimatedMaxes() == ["back-squat": 368])
    }

    private func rows(in folder: TemporaryFolder) throws -> [Row] {
        try DatabaseQueue(path: folder.database.path).read { database in
            try Row.fetchAll(database, sql: "SELECT * FROM estimated_max")
        }
    }

    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        return queue
    }
}
