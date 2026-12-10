import Core
import Foundation
import Testing
import Training

/// What `health_day`'s checks take (`Migrations+HealthDays.swift`): a day with a number they would refuse keeps its
/// other numbers, so one bad value never stops a save. Made-up numbers.
struct HealthDayStorableTests {
    private let day = Day(Date(timeIntervalSince1970: 1_787_227_200), in: .gmt)

    @Test func aDayWithinEveryRangeIsKeptWhole() {
        let full = HealthDay(
            day: day,
            recovery: 100,
            sleep: 0,
            strain: 21,
            hrv: 60.1,
            restingHeartRate: 50,
            minutesAsleep: 1_440,
            spo2: 95.5,
            skinTemperature: 33.7,
            breathingRate: 16.1)
        #expect(full.storable == full)
    }

    @Test func eachNumberTheTableRefusesIsTakenOutAndTheRestKept() {
        let bad = HealthDay(
            day: day,
            recovery: 101,
            sleep: -1,
            strain: 21.5,
            hrv: -3,
            restingHeartRate: .nan,
            minutesAsleep: 1_441,
            spo2: 100.5,
            skinTemperature: .infinity,
            breathingRate: 16.1)
        #expect(bad.storable == HealthDay(day: day, breathingRate: 16.1))
    }
}
