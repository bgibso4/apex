import Core
import Foundation

/// One day's readings in the app's terms: the morning's recovery and sleep, and the day's strain.
struct WhoopReading: Equatable, Sendable {
    var recovery: Int?
    var sleep: Int?
    var strain: Double?

    /// The days WHOOP's records cover, each by the day he woke: a recovery belongs to the night's sleep before it and
    /// the cycle that began with that sleep, whose strain grows through the day. A recovery not yet scored still
    /// gives the day its sleep and strain; one whose sleep is missing or unreadable gives no day, since its day
    /// cannot be told.
    static func days(
        recoveries: [WhoopRecovery], sleeps: [WhoopSleep], cycles: [WhoopCycle]
    ) -> [Day: Self] {
        let sleepsByID = Dictionary(sleeps.filter { !$0.nap }.map { ($0.id, $0) }) { first, _ in first }
        let strains = Dictionary(cycles.map { ($0.id, $0.score?.strain) }) { first, _ in first }
        var days: [Day: Self] = [:]
        for recovery in recoveries {
            guard let sleepID = recovery.sleepId, let sleep = sleepsByID[sleepID], let day = Self.wakeDay(of: sleep)
            else { continue }
            let score = recovery.scoreState == "SCORED" ? recovery.score?.recoveryScore : nil
            days[day] = Self(
                recovery: score.map { Int($0.rounded()) },
                sleep: sleep.score?.sleepPerformancePercentage.map { Int($0.rounded()) },
                strain: strains[recovery.cycleId].flatMap { $0 }
            )
        }
        return days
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
