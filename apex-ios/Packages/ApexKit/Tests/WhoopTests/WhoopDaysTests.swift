import Core
import Testing
import Training

@testable import Whoop

@Suite struct WhoopDaysTests {
    private func days() throws -> [Day: HealthDay] {
        let days = WhoopDays.days(
            recoveries: try WhoopFixtures.decode(WhoopFixtures.recoveries),
            sleeps: try WhoopFixtures.decode(WhoopFixtures.sleeps),
            cycles: try WhoopFixtures.decode(WhoopFixtures.cycles))
        return Dictionary(uniqueKeysWithValues: days.map { ($0.day, $0) })
    }

    @Test func eachMorningIsTheDayHeWokeWhereHeSleptWithAllNineNumbers() throws {
        #expect(
            try days()[WhoopFixtures.thursday]
                == HealthDay(
                    day: WhoopFixtures.thursday,
                    recovery: 72,
                    sleep: 88,
                    strain: 6.24,
                    hrv: 60.1,
                    restingHeartRate: 50,
                    minutesAsleep: 452,
                    spo2: 95.5,
                    skinTemperature: 33.7,
                    breathingRate: 16.1))
    }

    @Test func aFieldWhoopDoesNotSendIsLeftEmpty() throws {
        // Wednesday's sleep ends at 03:59 UTC, which is 22:59 on Tuesday five hours behind: that day, where he slept.
        let tuesday = WhoopFixtures.wednesday.adding(days: -1)
        #expect(
            try days()[tuesday]
                == HealthDay(day: tuesday, recovery: 40, sleep: 64, strain: 12.5, hrv: 40.2, restingHeartRate: 55))
        #expect(try days()[WhoopFixtures.wednesday] == nil)
    }

    @Test func theDaysAreOldestFirst() throws {
        let days = WhoopDays.days(
            recoveries: try WhoopFixtures.decode(WhoopFixtures.recoveries),
            sleeps: try WhoopFixtures.decode(WhoopFixtures.sleeps),
            cycles: try WhoopFixtures.decode(WhoopFixtures.cycles))
        #expect(days.map(\.day) == [WhoopFixtures.wednesday.adding(days: -1), WhoopFixtures.thursday])
    }

    @Test func aNapIsNeverTheNightsSleep() throws {
        #expect(try days()[WhoopFixtures.thursday]?.sleep == 88)
    }

    @Test func aRecoveryNotYetScoredGivesTheDayItsSleepAndStrainOnly() throws {
        let pending: [WhoopRecovery] = try WhoopFixtures.decode(
            #"{"records": [{"cycle_id": 2, "sleep_id": "sleep-thu", "score_state": "PENDING_SCORE", "score": null}]}"#)
        let days = WhoopDays.days(
            recoveries: pending,
            sleeps: try WhoopFixtures.decode(WhoopFixtures.sleeps),
            cycles: try WhoopFixtures.decode(WhoopFixtures.cycles)
        )
        #expect(
            days == [
                HealthDay(
                    day: WhoopFixtures.thursday,
                    sleep: 88,
                    strain: 6.24,
                    minutesAsleep: 452,
                    breathingRate: 16.1)
            ])
    }

    @Test func aRecoveryWhoseSleepIsMissingGivesNoDay() throws {
        let days = WhoopDays.days(
            recoveries: try WhoopFixtures.decode(WhoopFixtures.recoveries),
            sleeps: [],
            cycles: try WhoopFixtures.decode(WhoopFixtures.cycles)
        )
        #expect(days.isEmpty)
    }

    @Test func aNumberOutsideWhatIsKeptIsLeftOutAndTheDayKept() throws {
        let odd: [WhoopRecovery] = try WhoopFixtures.decode(
            #"{"records": [{"cycle_id": 2, "sleep_id": "sleep-thu", "score_state": "SCORED","#
                + #" "score": {"recovery_score": 140, "resting_heart_rate": 50, "hrv_rmssd_milli": 60.1}}]}"#)
        let days = WhoopDays.days(
            recoveries: odd,
            sleeps: try WhoopFixtures.decode(WhoopFixtures.sleeps),
            cycles: try WhoopFixtures.decode(WhoopFixtures.cycles)
        )
        #expect(days.first?.recovery == nil)
        #expect(days.first?.hrv == 60.1)
    }
}
