import Core
import Foundation
import Testing

@testable import Training

/// The old app's `daily_health`, which has a home now (Ben, 2026-12-09, pick 1B): each day with all nine numbers.
/// Made-up numbers, never Ben's.
struct CarryOverHealthDaysTests {
    private static func carried(_ rows: [OldRecords.DailyHealth]) -> CarryOver {
        CarryOver(OldRecords(dailyHealth: rows), zone: CarryOverTests.zone)
    }

    private static let full = OldRecords.DailyHealth(
        date: "2026-08-03",
        source: "whoop",
        recovery: 71.6,
        sleep: 64.4,
        strain: 12.5,
        hrv: 60.1,
        restingHeartRate: 50,
        minutesAsleep: 452,
        spo2: 95.5,
        skinTemperature: 33.7,
        breathingRate: 16.1)

    @Test func aDayComesOverWithAllNineNumbersItsScoresWhole() throws {
        let carried = Self.carried([Self.full])
        let day = try #require(carried.healthDays.first)
        #expect(
            day
                == HealthDay(
                    day: try #require(Day(iso: "2026-08-03")),
                    recovery: 72,
                    sleep: 64,
                    strain: 12.5,
                    hrv: 60.1,
                    restingHeartRate: 50,
                    minutesAsleep: 452,
                    spo2: 95.5,
                    skinTemperature: 33.7,
                    breathingRate: 16.1))
        #expect(carried.report.written.healthDays == 1)
        #expect(carried.report.read["daily_health"] == 1)
        #expect(carried.report.leftOut.isEmpty)
    }

    @Test func aDayWithSomeNumbersComesOverWithTheRestEmpty() throws {
        let carried = Self.carried([OldRecords.DailyHealth(date: "2026-08-03", source: "whoop", strain: 4.2)])
        let day = try #require(carried.healthDays.first)
        #expect(day.strain == 4.2)
        #expect(day.recovery == nil)
        #expect(day.minutesAsleep == nil)
    }

    @Test func aDayWithNoNumberIsLeftOutAndCounted() {
        let carried = Self.carried([OldRecords.DailyHealth(date: "2026-08-03", source: "whoop")])
        #expect(carried.healthDays.isEmpty)
        #expect(carried.report.leftOut == [.noNumbers: 1])
    }

    @Test func aDayOfAnotherSourceIsLeftOutAndCounted() {
        var garmin = Self.full
        garmin.source = "garmin"
        let carried = Self.carried([garmin])
        #expect(carried.healthDays.isEmpty)
        #expect(carried.report.leftOut == [.otherSource: 1])
    }

    @Test func aDateNoCalendarHasIsLeftOutAndCounted() {
        var bad = Self.full
        bad.date = "2026-02-30"
        let carried = Self.carried([bad])
        #expect(carried.healthDays.isEmpty)
        #expect(carried.report.leftOut == [.notADay: 1])
    }

    @Test(arguments: [
        OldRecords.DailyHealth(date: "2026-08-03", source: "whoop", recovery: 101),
        OldRecords.DailyHealth(date: "2026-08-03", source: "whoop", sleep: -1),
        OldRecords.DailyHealth(date: "2026-08-03", source: "whoop", strain: 21.5),
        OldRecords.DailyHealth(date: "2026-08-03", source: "whoop", hrv: -3),
        OldRecords.DailyHealth(date: "2026-08-03", source: "whoop", minutesAsleep: 1_441),
        OldRecords.DailyHealth(date: "2026-08-03", source: "whoop", spo2: 100.5),
        OldRecords.DailyHealth(date: "2026-08-03", source: "whoop", breathingRate: .infinity),
        OldRecords.DailyHealth(date: "2026-08-03", source: "whoop", recovery: .nan),
        OldRecords.DailyHealth(date: "2026-08-03", source: "whoop", sleep: 1e300),
    ])
    func aDayWithANumberTheTableRefusesIsLeftOutAndCounted(_ row: OldRecords.DailyHealth) {
        let carried = Self.carried([row])
        #expect(carried.healthDays.isEmpty)
        #expect(carried.report.leftOut == [.outsideTable: 1])
    }

    @Test func dailyHealthIsNoLongerATableWithNoHome() {
        let carried = CarryOver(
            OldRecords(dailyHealth: [Self.full], unhomed: ["weekly_checkins": 2]), zone: CarryOverTests.zone)
        #expect(carried.report.leftOut[.noHome("daily_health")] == nil)
        #expect(carried.report.leftOut[.noHome("weekly_checkins")] == 2)
    }
}

/// The import's report once the store found WHOOP had saved some of the old days.
struct CarryOverReportKeepingSavedTests {
    @Test func daysWhoopHadSavedMoveFromWrittenToLeftOut() {
        let report = CarryOverReport(
            read: ["daily_health": 3],
            written: CarryOver.Counts(healthDays: 3),
            leftOut: [.noNumbers: 1],
            daysThatDisagree: 0)
        let kept = report.keepingSaved(2)
        #expect(kept.written.healthDays == 1)
        #expect(kept.leftOut == [.noNumbers: 1, .alreadySaved: 2])
        #expect(kept.read == report.read)
    }

    @Test func noneSavedChangesNothing() {
        let report = CarryOverReport(
            read: [:], written: CarryOver.Counts(healthDays: 3), leftOut: [:], daysThatDisagree: 0)
        #expect(report.keepingSaved(0) == report)
    }
}
