import Core

/// The old app's `daily_health` (Ben, 2026-12-09, `docs/decisions/2026-12-09-daily-health/`, pick 1B): each day with
/// all nine numbers, its date kept as the old app wrote it. Its `raw_json` and `synced_at` stay behind.
extension Fitting {
    /// Each old day the `health_day` table takes. A row with no number, from a source other than WHOOP, on a date no
    /// calendar has, or with a number the table refuses is left out and counted.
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
            guard Self.fits(row) else {
                drop(.outsideTable)
                return nil
            }
            return HealthDay(
                day: day,
                recovery: row.recovery.map { Int($0.rounded()) },
                sleep: row.sleep.map { Int($0.rounded()) },
                strain: row.strain,
                hrv: row.hrv,
                restingHeartRate: row.restingHeartRate,
                minutesAsleep: row.minutesAsleep,
                spo2: row.spo2,
                skinTemperature: row.skinTemperature,
                breathingRate: row.breathingRate)
        }
    }

    /// Whether `health_day`'s checks take the row's numbers (`Migrations+HealthDays.swift`): the percentages 0 to
    /// 100, strain WHOOP's 0 to 21, time asleep no more than a day, and the rest no less than nothing. A row they
    /// refuse would stop the whole import.
    private static func fits(_ row: OldRecords.DailyHealth) -> Bool {
        let within = { (value: Double?, range: ClosedRange<Double>) in value.map { range.contains($0) } ?? true }
        let percent = 0.0...100
        let unbounded = 0.0...Double.greatestFiniteMagnitude
        return within(row.recovery, percent) && within(row.sleep, percent) && within(row.spo2, percent)
            && within(row.strain, 0...21) && within(row.minutesAsleep.map(Double.init), 0...1_440)
            && [row.hrv, row.restingHeartRate, row.skinTemperature, row.breathingRate].allSatisfy {
                within($0, unbounded)
            }
    }
}
