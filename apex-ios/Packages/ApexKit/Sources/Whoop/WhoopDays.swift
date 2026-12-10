import Core
import Foundation
import Training

/// WHOOP's records as the days they cover, in the app's terms (`HealthDay`).
enum WhoopDays {
    /// The days WHOOP's records cover, each by the day he woke: a recovery belongs to the night's sleep before it and
    /// the cycle that began with that sleep, whose strain grows through the day. The recovery gives the day its
    /// recovery, HRV, resting heart rate, SpO2 and skin temperature once scored; the sleep its performance, time
    /// asleep and breathing rate. A recovery not yet scored still gives the day its sleep and strain; one whose sleep
    /// is missing or unreadable gives no day, since its day cannot be told. A number outside what is kept is left out
    /// (`HealthDay.storable`), so one odd value never stops the save.
    static func days(recoveries: [WhoopRecovery], sleeps: [WhoopSleep], cycles: [WhoopCycle]) -> [HealthDay] {
        let sleepsByID = Dictionary(sleeps.filter { !$0.nap }.map { ($0.id, $0) }) { first, _ in first }
        let strains = Dictionary(cycles.map { ($0.id, $0.score?.strain) }) { first, _ in first }
        var days: [Day: HealthDay] = [:]
        for recovery in recoveries {
            guard let sleepID = recovery.sleepId, let sleep = sleepsByID[sleepID], let day = Self.wakeDay(of: sleep)
            else { continue }
            let score = recovery.scoreState == "SCORED" ? recovery.score : nil
            days[day] =
                HealthDay(
                    day: day,
                    recovery: score.map { Int($0.recoveryScore.rounded()) },
                    sleep: sleep.score?.sleepPerformancePercentage.map { Int($0.rounded()) },
                    strain: strains[recovery.cycleId].flatMap { $0 },
                    hrv: score?.hrvRmssdMilli,
                    restingHeartRate: score?.restingHeartRate,
                    minutesAsleep: sleep.score?.stageSummary.flatMap(Self.minutesAsleep),
                    spo2: score?.spo2Percentage,
                    skinTemperature: score?.skinTempCelsius,
                    breathingRate: sleep.score?.respiratoryRate
                ).storable
        }
        return days.values.sorted { $0.day < $1.day }
    }

    /// Light, deep and REM sleep together, in whole minutes; none when WHOOP sent none of the three.
    private static func minutesAsleep(_ stages: WhoopSleep.StageSummary) -> Int? {
        let parts = [
            stages.totalLightSleepTimeMilli, stages.totalSlowWaveSleepTimeMilli, stages.totalRemSleepTimeMilli,
        ]
        .compactMap(\.self)
        guard !parts.isEmpty else { return nil }
        return Int((parts.reduce(0, +) / 60_000).rounded())
    }

    /// The day he woke from `sleep`, where he slept.
    private static func wakeDay(of sleep: WhoopSleep) -> Day? {
        guard let end = Self.moment(sleep.end), let zone = Self.zone(sleep.timezoneOffset) else { return nil }
        return Day(end, in: zone)
    }

    /// WHOOP's time, with or without fractions of a second.
    private static func moment(_ text: String) -> Date? {
        // try?: a time in any other form gives no day, and its record is left out (`days`).
        let precise = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text)
        // try?: as above.
        return precise ?? (try? Date.ISO8601FormatStyle().parse(text))
    }

    /// "-05:00" as a time zone.
    private static func zone(_ offset: String) -> TimeZone? {
        let parts = offset.dropFirst().split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2, let sign = offset.first, "+-".contains(sign) else { return nil }
        let seconds = (parts[0] * 3600 + parts[1] * 60) * (sign == "-" ? -1 : 1)
        return TimeZone(secondsFromGMT: seconds)
    }
}
