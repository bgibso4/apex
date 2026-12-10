import Core
import Foundation
import Testing
import Training

/// A day's recovery report, from the days saved on the phone (Ben, 2026-12-09): what the Recovery card shows.
/// Made-up numbers, never Ben's.
struct RecoveryReportTests {
    private let today = Day(Date(timeIntervalSince1970: 1_787_227_200), in: .gmt)

    @Test func aDayNothingIsSavedForHasNoReport() {
        #expect(RecoveryReport(on: today, days: 7, from: [HealthDay(day: today.adding(days: -1), recovery: 50)]) == nil)
    }

    @Test func theReportIsTheDaysOldestFirstWithTheDaysSleepAndStrain() {
        let report = RecoveryReport(
            on: today,
            days: 3,
            from: [
                HealthDay(day: today.adding(days: -2), recovery: 60, sleep: 70, strain: 14),
                HealthDay(day: today, recovery: 78, sleep: 84, strain: 6.2),
            ])
        #expect(
            report?.days == [
                RecoveryReport.Score(day: today.adding(days: -2), percent: 60),
                RecoveryReport.Score(day: today.adding(days: -1), percent: nil),
                RecoveryReport.Score(day: today, percent: 78),
            ])
        #expect(report?.sleep == 84)
        #expect(report?.strain == 6.2)
    }

    @Test func theAverageIsOfTheScoredDaysOfTheThirtyEndingOnTheDay() {
        let report = RecoveryReport(
            on: today,
            days: 7,
            from: [
                HealthDay(day: today, recovery: 80), HealthDay(day: today.adding(days: -29), recovery: 61),
                HealthDay(day: today.adding(days: -30), recovery: 0), HealthDay(day: today.adding(days: -3), sleep: 50),
            ])
        #expect(report?.thirtyDayAverage == 71)
    }

    @Test func aDayWithNoScoreYetHasNoAverageFromNothing() {
        let report = RecoveryReport(on: today, days: 1, from: [HealthDay(day: today, sleep: 80, strain: 2)])
        #expect(report?.thirtyDayAverage == nil)
        #expect(report?.days == [RecoveryReport.Score(day: today, percent: nil)])
    }
}
