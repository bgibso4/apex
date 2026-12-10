import Core
import Foundation
import GRDB
import Synchronization
import Testing
import Training

@testable import Store

/// The days a wearable measured, kept on the phone (Ben, 2026-12-09, `docs/decisions/2026-12-09-daily-health/`):
/// saved in one write, replaced in place, never removed by a save that leaves them out. Made-up numbers.
struct HealthDayStoreTests {
    private static let thursday = Day(iso: "2026-08-20") ?? Day(Date.distantPast, in: .gmt)

    private static let full = HealthDay(
        day: thursday,
        recovery: 72,
        sleep: 88,
        strain: 6.2,
        hrv: 60.1,
        restingHeartRate: 50,
        minutesAsleep: 452,
        spo2: 95.5,
        skinTemperature: 33.7,
        breathingRate: 16.1)

    @Test func aDaySavedIsReadBackWithEveryNumber() throws {
        let store = try Store(.inMemory)

        try store.saveHealthDays([Self.full], from: .whoop)

        #expect(try store.healthDays(from: .whoop, between: Self.thursday, and: Self.thursday) == [Self.full])
    }

    @Test func aDaySavedAgainIsReplacedInPlaceKeepingItsRowAndWhenItWasMade() throws {
        let clock = try Clock(["2026-08-20T12:00:00.000Z", "2026-08-20T18:00:00.000Z"])
        let store = try Store(.inMemory, now: clock.now)
        try store.saveHealthDays([HealthDay(day: Self.thursday, recovery: 72, strain: 2)], from: .whoop)
        let id = try Self.ids(in: store)

        try store.saveHealthDays([HealthDay(day: Self.thursday, recovery: 70, strain: 9.4)], from: .whoop)

        #expect(
            try store.healthDays(from: .whoop, between: Self.thursday, and: Self.thursday)
                == [HealthDay(day: Self.thursday, recovery: 70, strain: 9.4)])
        #expect(try Self.ids(in: store) == id)
        let times = try store.queue.read { database in
            try Row.fetchOne(database, sql: "SELECT created_at, updated_at FROM health_day")
        }
        #expect(times?["created_at"] == "2026-08-20T12:00:00.000Z")
        #expect(times?["updated_at"] == "2026-08-20T18:00:00.000Z")
    }

    @Test func aDayLeftOutOfASaveIsKept() throws {
        let store = try Store(.inMemory)
        let wednesday = Self.thursday.adding(days: -1)
        try store.saveHealthDays([HealthDay(day: wednesday, recovery: 40), Self.full], from: .whoop)

        try store.saveHealthDays([HealthDay(day: Self.thursday, recovery: 75)], from: .whoop)

        #expect(
            try store.healthDays(from: .whoop, between: wednesday, and: Self.thursday).map(\.recovery) == [40, 75])
    }

    @Test func theReadIsTheDaysBetweenTheTwoOldestFirst() throws {
        let store = try Store(.inMemory)
        let days = (0..<5).map { HealthDay(day: Self.thursday.adding(days: -$0), recovery: 50 + $0) }
        try store.saveHealthDays(days, from: .whoop)

        let read = try store.healthDays(
            from: .whoop, between: Self.thursday.adding(days: -3), and: Self.thursday.adding(days: -1))

        #expect(read.map(\.recovery) == [53, 52, 51])
    }

    @Test func aSaveRingsTheBellOnceAndAnEmptySaveWritesNothing() throws {
        let bell = StorageBell()
        let rings = Rings()
        bell.listen { rings.add() }
        let store = try Store(.inMemory, bell: bell)

        try store.saveHealthDays([], from: .whoop)
        try store.saveHealthDays([Self.full, HealthDay(day: Self.thursday.adding(days: 1), sleep: 80)], from: .whoop)

        #expect(rings.count == 1)
    }

    @Test func aSaveTheTableRefusesWritesNoDayOfIt() throws {
        let store = try Store(.inMemory)
        let refused = HealthDay(day: Self.thursday.adding(days: -1), recovery: 140)

        #expect(throws: DatabaseError.self) { try store.saveHealthDays([Self.full, refused], from: .whoop) }
        #expect(try store.healthDays(from: .whoop, between: refused.day, and: Self.thursday).isEmpty)
    }

    @Test func aDayNoCalendarHasIsSaidWhenRead() throws {
        let store = try Store(.inMemory)
        try store.queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO health_day (id, day, source, created_at, updated_at)
                    VALUES ('0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b', '2026-08-32', 'whoop', ?, ?)
                    """, arguments: ["2026-08-20T12:00:00.000Z", "2026-08-20T12:00:00.000Z"])
        }

        #expect(throws: StoreError.notADay("2026-08-32")) {
            try store.healthDays(from: .whoop, between: Self.thursday, and: Self.thursday.adding(days: 30))
        }
    }

    @Test func healthDaysAreNotRecordsSoTheImportAndWelcomeBackStayOpen() throws {
        let store = try Store(.inMemory)

        try store.saveHealthDays([Self.full], from: .whoop)

        #expect(try !store.holdsRecords())
    }

    private static func ids(in store: Store) throws -> [String] {
        try store.queue.read { try String.fetchAll($0, sql: "SELECT id FROM health_day") }
    }
}

/// Counts the bell's rings.
private final class Rings: Sendable {
    private let rings = Mutex(0)
    var count: Int { rings.withLock { $0 } }
    func add() { rings.withLock { $0 += 1 } }
}
