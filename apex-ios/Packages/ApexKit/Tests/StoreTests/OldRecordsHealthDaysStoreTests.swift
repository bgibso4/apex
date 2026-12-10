import Core
import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// The old app's days of health data brought over (Ben, 2026-12-09, `docs/decisions/2026-12-09-daily-health/`): each
/// written only where WHOOP has saved no row for its day, and days WHOOP saved never closing the import. Made-up
/// numbers.
struct OldRecordsHealthDaysStoreTests {
    /// The old file of `OldRecordsStoreTests`, with three days of health data: two full, one with no number.
    private static func oldFile(in folder: TemporaryFolder) throws -> URL {
        let url = try OldRecordsStoreTests.oldFile(in: folder)
        let queue = try DatabaseQueue(path: url.path)
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO daily_health (date, source, recovery_score, sleep_score, hrv_rmssd, resting_hr,
                        strain_score, sleep_duration_min, spo2, skin_temp_celsius, respiratory_rate, raw_json,
                        synced_at)
                    VALUES ('2026-08-10', 'whoop', 66.4, 81, 55.2, 52, 10.3, 431, 96.1, 33.9, 15.4, '{}',
                            '2026-08-10T12:00:00.000Z'),
                        ('2026-08-11', 'whoop', 40, 60, 38, 58, 15, 380.6, NULL, NULL, NULL, NULL,
                            '2026-08-11T12:00:00.000Z'),
                        ('2026-08-12', 'whoop', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
                            '2026-08-12T12:00:00.000Z');
                    """)
        }
        try queue.close()
        return url
    }

    private static func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    @Test func theOldDaysComeOverWithAllNineNumbers() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.inMemory)

        let report = try store.bringOver(from: try Self.oldFile(in: folder), zone: OldRecordsStoreTests.zone)

        let days = try store.healthDays(
            from: .whoop, between: try Self.day("2026-08-01"), and: try Self.day("2026-08-31"))
        #expect(
            days == [
                HealthDay(
                    day: try Self.day("2026-08-10"),
                    recovery: 66,
                    sleep: 81,
                    strain: 10.3,
                    hrv: 55.2,
                    restingHeartRate: 52,
                    minutesAsleep: 431,
                    spo2: 96.1,
                    skinTemperature: 33.9,
                    breathingRate: 15.4),
                HealthDay(
                    day: try Self.day("2026-08-11"),
                    recovery: 40,
                    sleep: 60,
                    strain: 15,
                    hrv: 38,
                    restingHeartRate: 58,
                    minutesAsleep: 381),
            ])
        #expect(report.written.healthDays == 2)
        #expect(report.read["daily_health"] == 3)
        #expect(report.leftOut[.noNumbers] == 1)
        #expect(report.leftOut[.noHome("daily_health")] == nil)
    }

    @Test func daysWhoopSavedDoNotCloseTheImportAndWhoopsDayWins() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.inMemory)
        let whoops = HealthDay(day: try Self.day("2026-08-11"), recovery: 45, sleep: 70, strain: 9)
        try store.saveHealthDays([whoops], from: .whoop)

        let report = try store.bringOver(from: try Self.oldFile(in: folder), zone: OldRecordsStoreTests.zone)

        let days = try store.healthDays(
            from: .whoop, between: try Self.day("2026-08-10"), and: try Self.day("2026-08-11"))
        #expect(days.map(\.recovery) == [66, 45])
        #expect(days.last == whoops)
        #expect(report.written.healthDays == 1)
        #expect(report.leftOut[.alreadySaved] == 1)
        #expect(report.written.workouts == 1)
    }
}
