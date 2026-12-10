import Core

/// The old app's `daily_health` (Ben, 2026-12-09, `docs/decisions/2026-12-09-daily-health/`, pick 1B): each day with
/// all nine numbers, its date kept as the old app wrote it. Its `raw_json` and `synced_at` stay behind.
extension Fitting {
    /// Each old day the `health_day` table takes. A row with no number, from a source other than WHOOP, on a date no
    /// calendar has, or with a number the table refuses (`HealthDay.storable`) is left out and counted.
    mutating func healthDays() -> [HealthDay] {
        old.dailyHealth.compactMap { row in
            guard row.source == HealthSource.whoop.rawValue else {
                drop(.otherSource)
                return nil
            }
            guard let day = Day(iso: row.date) else {
                drop(.notADay)
                return nil
            }
            let numbers = [
                row.recovery, row.sleep, row.strain, row.hrv, row.restingHeartRate, row.minutesAsleep.map(Double.init),
                row.spo2, row.skinTemperature, row.breathingRate,
            ]
            guard numbers.contains(where: { $0 != nil }) else {
                drop(.noNumbers)
                return nil
            }
            // A score no whole number holds (not finite, or beyond Int) is outside the table too.
            let recovery = row.recovery.map { Int(exactly: $0.rounded()) }
            let sleep = row.sleep.map { Int(exactly: $0.rounded()) }
            guard recovery != .some(nil), sleep != .some(nil) else {
                drop(.outsideTable)
                return nil
            }
            let fitted = HealthDay(
                day: day,
                recovery: recovery.flatMap(\.self),
                sleep: sleep.flatMap(\.self),
                strain: row.strain,
                hrv: row.hrv,
                restingHeartRate: row.restingHeartRate,
                minutesAsleep: row.minutesAsleep,
                spo2: row.spo2,
                skinTemperature: row.skinTemperature,
                breathingRate: row.breathingRate)
            // A number the table would refuse: the row is left out whole, as a set's is, and counted.
            guard fitted.storable == fitted else {
                drop(.outsideTable)
                return nil
            }
            return fitted
        }
    }
}
