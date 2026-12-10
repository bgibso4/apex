import Core
import Foundation
import GRDB
import Training

/// The `health_day` table: every statement that reads or writes it (Ben, 2026-12-09,
/// `docs/decisions/2026-12-09-daily-health/`). One row per day per source; a wearable's update replaces a day in
/// place, and the old records' import fills only days no row holds.
extension Store: HealthDayStorage {
    public func saveHealthDays(_ days: [HealthDay], from source: HealthSource) throws {
        guard !days.isEmpty else { return }
        let made = Stored.instant(now())
        try write { database in
            for day in days {
                try Self.insert(
                    day,
                    from: source,
                    made: made,
                    onConflict: """
                        DO UPDATE SET recovery = excluded.recovery, sleep = excluded.sleep, strain = excluded.strain,
                            hrv = excluded.hrv, resting_heart_rate = excluded.resting_heart_rate,
                            minutes_asleep = excluded.minutes_asleep, spo2 = excluded.spo2,
                            skin_temperature = excluded.skin_temperature, breathing_rate = excluded.breathing_rate,
                            updated_at = MAX(excluded.updated_at, created_at)
                        """,
                    in: database)
            }
        }
    }

    public func healthDays(from source: HealthSource, between first: Day, and last: Day) throws -> [HealthDay] {
        let rows = try queue.read { database in
            try Row.fetchAll(
                database,
                sql: """
                    SELECT day, recovery, sleep, strain, hrv, resting_heart_rate, minutes_asleep, spo2,
                        skin_temperature, breathing_rate
                    FROM health_day WHERE source = ? AND day BETWEEN ? AND ? ORDER BY day
                    """,
                arguments: [source.rawValue, first.iso, last.iso])
        }
        return try rows.map { row in
            let text: String = row["day"]
            guard let day = Day(iso: text) else { throw StoreError.notADay(text) }
            return HealthDay(
                day: day,
                recovery: row["recovery"],
                sleep: row["sleep"],
                strain: row["strain"],
                hrv: row["hrv"],
                restingHeartRate: row["resting_heart_rate"],
                minutesAsleep: row["minutes_asleep"],
                spo2: row["spo2"],
                skinTemperature: row["skin_temperature"],
                breathingRate: row["breathing_rate"])
        }
    }

    /// The old records' day, written only where no row holds that day already: WHOOP's own is the fresher copy. True
    /// when it was written.
    static func insertIfNone(_ day: HealthDay, made: String, in database: Database) throws -> Bool {
        try insert(day, from: .whoop, made: made, onConflict: "DO NOTHING", in: database)
        return database.changesCount > 0
    }

    /// `day` as a new row, `onConflict` deciding what a row already holding its day and source becomes.
    private static func insert(
        _ day: HealthDay, from source: HealthSource, made: String, onConflict: String, in database: Database
    ) throws {
        try database.execute(
            sql: """
                INSERT INTO health_day (id, day, source, recovery, sleep, strain, hrv, resting_heart_rate,
                    minutes_asleep, spo2, skin_temperature, breathing_rate, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT (day, source) \(onConflict)
                """,
            arguments: [
                Stored.id(UUID()), day.day.iso, source.rawValue, day.recovery, day.sleep, day.strain, day.hrv,
                day.restingHeartRate, day.minutesAsleep, day.spo2, day.skinTemperature, day.breathingRate, made, made,
            ])
    }
}
