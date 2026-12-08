import Core
import Testing
import Training

@testable import Whoop

@Suite struct WhoopCopyTests {
    private let today = WhoopFixtures.thursday

    @Test func aDayTheCopyDoesNotHoldHasNoReport() {
        let copy = WhoopCopy(days: [today.adding(days: -1): WhoopReading(recovery: 50)])
        #expect(copy.report(on: today, days: 7) == nil)
    }

    @Test func theReportIsTheDaysOldestFirstWithTheDaysSleepAndStrain() {
        let copy = WhoopCopy(days: [
            today: WhoopReading(recovery: 78, sleep: 84, strain: 6.2),
            today.adding(days: -2): WhoopReading(recovery: 60, sleep: 70, strain: 14),
        ])
        let report = copy.report(on: today, days: 3)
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
        let copy = WhoopCopy(days: [
            today: WhoopReading(recovery: 80),
            today.adding(days: -29): WhoopReading(recovery: 61),
            today.adding(days: -30): WhoopReading(recovery: 0),
            today.adding(days: -3): WhoopReading(recovery: nil, sleep: 50),
        ])
        #expect(copy.report(on: today, days: 7)?.thirtyDayAverage == 71)
    }

    @Test func aDayWithNoScoreYetHasNoAverageFromNothing() {
        let copy = WhoopCopy(days: [today: WhoopReading(recovery: nil, sleep: 80, strain: 2)])
        #expect(copy.report(on: today, days: 1)?.thirtyDayAverage == nil)
        #expect(copy.report(on: today, days: 1)?.days == [RecoveryReport.Score(day: today, percent: nil)])
    }
}
