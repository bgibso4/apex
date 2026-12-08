import Core
import Testing
import Training

@testable import Whoop

@Suite struct WhoopReadingTests {
    private func days() throws -> [Day: WhoopReading] {
        WhoopReading.days(
            recoveries: try WhoopFixtures.decode(WhoopFixtures.recoveries),
            sleeps: try WhoopFixtures.decode(WhoopFixtures.sleeps),
            cycles: try WhoopFixtures.decode(WhoopFixtures.cycles))
    }

    @Test func eachMorningIsTheDayHeWokeWhereHeSleptWithItsCyclesStrain() throws {
        let days = try days()
        #expect(days[WhoopFixtures.thursday] == WhoopReading(recovery: 72, sleep: 88, strain: 6.24))
    }

    @Test func aWakingBeforeMidnightUTCIsStillTheDayWhereHeSlept() throws {
        // Wednesday's sleep ends at 03:59 UTC, which is 22:59 on Tuesday five hours behind.
        let days = try days()
        #expect(days[WhoopFixtures.wednesday.adding(days: -1)] == WhoopReading(recovery: 40, sleep: 64, strain: 12.5))
        #expect(days[WhoopFixtures.wednesday] == nil)
    }

    @Test func aNapIsNeverTheNightsSleep() throws {
        #expect(try days()[WhoopFixtures.thursday]?.sleep == 88)
    }

    @Test func aRecoveryNotYetScoredGivesTheDayItsSleepAndStrainOnly() throws {
        let pending: [WhoopRecovery] = try WhoopFixtures.decode(
            #"{"records": [{"cycle_id": 2, "sleep_id": "sleep-thu", "score_state": "PENDING_SCORE", "score": null}]}"#)
        let days = WhoopReading.days(
            recoveries: pending,
            sleeps: try WhoopFixtures.decode(WhoopFixtures.sleeps),
            cycles: try WhoopFixtures.decode(WhoopFixtures.cycles)
        )
        #expect(days[WhoopFixtures.thursday] == WhoopReading(recovery: nil, sleep: 88, strain: 6.24))
    }

    @Test func aRecoveryWhoseSleepIsMissingGivesNoDay() throws {
        let days = WhoopReading.days(
            recoveries: try WhoopFixtures.decode(WhoopFixtures.recoveries),
            sleeps: [],
            cycles: try WhoopFixtures.decode(WhoopFixtures.cycles)
        )
        #expect(days.isEmpty)
    }
}
