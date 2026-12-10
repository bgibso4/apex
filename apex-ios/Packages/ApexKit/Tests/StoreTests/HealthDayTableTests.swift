import Foundation
import GRDB
import Testing

@testable import Store

/// The table migration `v28` makes, `health_day`: a day of a wearable's numbers. What it takes, and each shape it
/// refuses. Rows go in as SQL, past the store's own statements, as a restore or a later writer could.
struct HealthDayTableTests {
    private static let moment = "2026-08-20T14:03:27.123Z"

    /// A row the table accepts. A test changes one value and expects the table to refuse it.
    private struct Row {
        var id = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
        var day = "2026-08-20"
        var source = "whoop"
        var recovery: Int? = 72
        var sleep: Int? = 88
        var strain: Double? = 6.2
        var hrv: Double? = 60.1
        var restingHeartRate: Double? = 50
        var minutesAsleep: Int? = 452
        var spo2: Double? = 95.5
        var skinTemperature: Double? = 33.7
        var breathingRate: Double? = 16.1
        var createdAt = HealthDayTableTests.moment
        var updatedAt = HealthDayTableTests.moment

        func insert(into queue: DatabaseQueue) throws {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO health_day (id, day, source, recovery, sleep, strain, hrv, resting_heart_rate,
                            minutes_asleep, spo2, skin_temperature, breathing_rate, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [
                        id, day, source, recovery, sleep, strain, hrv, restingHeartRate, minutesAsleep, spo2,
                        skinTemperature, breathingRate, createdAt, updatedAt,
                    ])
            }
        }
    }

    private static let otherID = "1b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"

    @Test func theTableTakesADayWithEveryNumber() throws {
        try Row().insert(into: try migrated())
    }

    @Test func theTableTakesADayWithNoNumber() throws {
        try Row(
            recovery: nil,
            sleep: nil,
            strain: nil,
            hrv: nil,
            restingHeartRate: nil,
            minutesAsleep: nil,
            spo2: nil,
            skinTemperature: nil,
            breathingRate: nil
        ).insert(into: try migrated())
    }

    @Test func aSourceHasOneRowADay() throws {
        let queue = try migrated()
        try Row().insert(into: queue)
        #expect(throws: DatabaseError.self) { try Row(id: Self.otherID).insert(into: queue) }
        try Row(id: Self.otherID, day: "2026-08-21").insert(into: queue)
    }

    @Test(arguments: ["garmin", "", "WHOOP"])
    func theTableRefusesASourceOtherThanWhoop(source: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Row(source: source).insert(into: queue) }
    }

    @Test(arguments: ["", "2026-8-20", "2026-08-20T00:00:00.000Z", "20260820"])
    func theTableRefusesABadDay(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Row(day: text).insert(into: queue) }
    }

    @Test(arguments: ["", "not-a-uuid", "0B5F8A52-3C1D-4E6F-9A7B-1C2D3E4F5A6B"])
    func theTableRefusesAnIdThatIsNotALowercaseUUID(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Row(id: text).insert(into: queue) }
    }

    @Test(arguments: [-1, 101])
    func theTableRefusesARecoveryOrSleepOutsideAHundred(value: Int) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Row(recovery: value).insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Row(sleep: value).insert(into: queue) }
    }

    @Test(arguments: [-0.1, 21.1])
    func theTableRefusesAStrainOutsideWhoopsScale(value: Double) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Row(strain: value).insert(into: queue) }
    }

    @Test func theTableRefusesNumbersBelowNothingAndMoreThanADayAsleep() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try Row(hrv: -1).insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Row(restingHeartRate: -1).insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Row(minutesAsleep: -1).insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Row(minutesAsleep: 1_441).insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Row(spo2: 100.5).insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Row(skinTemperature: -1).insert(into: queue) }
        #expect(throws: DatabaseError.self) { try Row(breathingRate: -1).insert(into: queue) }
    }

    @Test func aRowCannotHaveChangedBeforeItWasMade() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) {
            try Row(createdAt: "2026-08-20T14:03:27.124Z").insert(into: queue)
        }
    }

    @Test func aDatabaseBeforeV28KeepsItsRowsAndGainsAnEmptyTable() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v27")
        try queue.write { database in
            try database.execute(
                sql: "INSERT INTO estimated_max (id, lift_id, pounds, created_at, updated_at) VALUES (?, ?, ?, ?, ?)",
                arguments: [Self.otherID, "back-squat", 300, Self.moment, Self.moment])
        }

        try Migrations.migrator.migrate(queue)

        let counts = try queue.read { database in
            try ["estimated_max", "health_day"].map { try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM \($0)") }
        }
        #expect(counts == [1, 0])
    }

    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        return queue
    }
}
