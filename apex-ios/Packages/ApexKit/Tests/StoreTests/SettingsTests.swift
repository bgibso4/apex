import Core
import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// The `setting` table (migrations `v18` and `v21`): what it refuses, and the store's statements over it (`UnitsStorage`).
struct SettingsTests {
    /// A row the table accepts. A test changes one value and expects the table to refuse it.
    private struct Setting {
        var id = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
        var name = "weight"
        var value = "kg"
        var createdAt = "2026-08-20T14:03:27.123Z"
        var updatedAt = "2026-08-20T14:03:27.123Z"

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: "INSERT INTO setting (id, name, value, created_at, updated_at) VALUES (?, ?, ?, ?, ?)",
                    arguments: [id, name, value, createdAt, updatedAt])
            }
        }
    }

    private static let otherID = "00000000-0000-4000-8000-000000000002"

    /// Migration `v21` stopped listing names and values in SQL: the store's typed setters are the only writer, and a
    /// read takes the default for a value it does not know. A new setting is no longer a table rebuild.
    @Test(arguments: [
        ("weight", "lb"), ("weight", "kg"), ("distance", "mi"), ("distance", "km"), ("rest_timer", "off"),
        ("pain_check_in", "on"), ("cardio_focus", "running"),
    ])
    func theTableTakesEachSettingsValues(name: String, value: String) throws {
        try Setting(name: name, value: value).insert(into: try migrated())
    }

    @Test(arguments: [("weight", ""), ("", "kg")])
    func theTableRefusesASettingWithNoNameOrNoValue(name: String, value: String) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Setting(name: name, value: value).insert(into: queue) }
    }

    /// `v21` rebuilds the table without the list: what `v18`'s held comes through, one row a setting still.
    @Test func v21KeepsTheSettingsItHeld() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v20")
        try Setting().insert(into: queue)
        try Setting(id: Self.otherID, name: "distance", value: "km").insert(into: queue)

        try Migrations.migrator.migrate(queue, upTo: "v21")

        let rows = try queue.read { database in
            try Row.fetchAll(database, sql: "SELECT id, name, value, created_at FROM setting ORDER BY name")
        }
        #expect(rows.map { $0["name"] as String } == ["distance", "weight"])
        #expect(rows.map { $0["value"] as String } == ["km", "kg"])
        #expect(rows.map { $0["created_at"] as String } == ["2026-08-20T14:03:27.123Z", "2026-08-20T14:03:27.123Z"])
        #expect(throws: DatabaseError.self) {
            try Setting(id: "00000000-0000-4000-8000-000000000003").insert(into: queue)
        }
    }

    /// Rest timer and Pain check-in: on until switched off (the Settings demo draws both on, and both worked before
    /// they had a switch).
    @Test func noNotificationSettingIsOn() throws {
        #expect(try Store(.inMemory).notificationSettings() == NotificationSettings(restTimer: true, painCheckIn: true))
    }

    @Test func eachNotificationSettingIsStoredAloneAndReadBack() throws {
        let store = try Store(.inMemory)

        try store.setRestTimer(false)
        #expect(try store.notificationSettings() == NotificationSettings(restTimer: false, painCheckIn: true))

        try store.setPainCheckIn(false)
        try store.setRestTimer(true)
        #expect(try store.notificationSettings() == NotificationSettings(restTimer: true, painCheckIn: false))
        #expect(try store.units() == .standard)
    }

    /// A value the build does not know (a later build's, a backup's) reads as the default, never as a failure.
    @Test func aValueNotKnownIsTheDefault() throws {
        let store = try Store(.inMemory)
        try Setting(name: "rest_timer", value: "sometimes").insert(into: store.queue)
        try Setting(id: Self.otherID, name: "weight", value: "stone").insert(into: store.queue)

        #expect(try store.notificationSettings().restTimer)
        #expect(try store.units() == .standard)
    }

    @Test func aSettingHasOneRow() throws {
        let queue = try migrated()
        try Setting().insert(into: queue)

        #expect(throws: DatabaseError.self) { try Setting(id: Self.otherID, value: "lb").insert(into: queue) }
    }

    @Test func aRowHasAnIdAndCannotChangeBeforeItWasMade() throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) { try Setting(id: "not-an-id").insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Setting(updatedAt: "2026-08-20T14:03:27.122Z").insert(into: queue) }
    }

    /// `v18` makes its own table from `v15`'s schema: it needs neither `v16` nor `v17`.
    @Test func v18FollowsV15AndKeepsWhatItHeld() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v15")
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO estimated_max (id, lift_id, pounds, created_at, updated_at)
                    VALUES (?, 'back-squat', 368, '2026-08-20T14:03:27.123Z', '2026-08-20T14:03:27.123Z')
                    """,
                arguments: [Self.otherID])
        }
        try Migrations.migrator.migrate(queue, upTo: "v18")

        #expect(try queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM estimated_max") } == 1)
        try Setting().insert(into: queue)
    }

    @Test func noSettingIsTheStandardUnits() throws {
        #expect(try Store(.inMemory).units() == .standard)
    }

    @Test func eachSettingSetIsReadAndTheOtherIsLeftAlone() throws {
        let store = try Store(.inMemory)

        try store.setWeightUnit(.kilograms)
        #expect(try store.units() == Units(weight: .kilograms, distance: .miles))

        try store.setDistanceUnit(.kilometers)
        try store.setWeightUnit(.pounds)
        #expect(try store.units() == Units(weight: .pounds, distance: .kilometers))
    }

    /// Only the setting chosen has a row: no row is the standard unit, what Ben chose and never what follows.
    @Test func settingOneUnitWritesNoRowForTheOther() throws {
        let store = try Store(.inMemory)

        try store.setWeightUnit(.kilograms)

        let names = try store.queue.read { try String.fetchAll($0, sql: "SELECT name FROM setting") }
        #expect(names == ["weight"])
    }

    /// Changed in place, and never written before its making (a phone whose clock was ahead).
    @Test func aSettingIsChangedInPlace() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let clock = try Clock(["2026-08-03T10:00:00.000Z", "2026-08-03T09:00:00.000Z"])
        let store = try Store(.file(folder.database), now: clock.now)

        try store.setWeightUnit(.kilograms)
        try store.setWeightUnit(.pounds)

        let rows = try DatabaseQueue(path: folder.database.path).read { database in
            try Row.fetchAll(database, sql: "SELECT value, created_at, updated_at FROM setting")
        }
        #expect(rows.map { $0["value"] as String } == ["lb"])
        #expect(rows.map { $0["updated_at"] as String } == ["2026-08-03T10:00:00.000Z"])
    }

    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        return queue
    }
}
