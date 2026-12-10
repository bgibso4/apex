extension Migrations {
    /// A day of a wearable's health numbers (Ben, 2026-12-09, `docs/decisions/2026-12-09-daily-health/`, picks 1B and
    /// 2A): one row per day per source, `day` the day he woke where he slept (a date, no zone), `source` WHOOP's
    /// alone for now. All nine numbers the old app kept, each NULL when the source sent none: recovery and sleep
    /// performance 0 to 100, strain on WHOOP's 0 to 21, HRV in milliseconds, resting heart rate in beats a minute,
    /// time asleep in minutes (no more than a day), SpO2 a percentage, skin temperature in degrees Celsius, breathing
    /// rate in breaths a minute. A row with every number NULL is allowed: WHOOP sometimes reports a day it could not
    /// score. Not a record for the old records' import or Welcome back (`Store.holdsRecords`).
    static let healthDayV28 = """
        CREATE TABLE health_day (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            day TEXT NOT NULL CHECK (day GLOB '\(Stored.dayShape)'),
            source TEXT NOT NULL CHECK (source IN ('whoop')),
            recovery INTEGER CHECK (recovery BETWEEN 0 AND 100),
            sleep INTEGER CHECK (sleep BETWEEN 0 AND 100),
            strain REAL CHECK (strain BETWEEN 0 AND 21),
            hrv REAL CHECK (hrv >= 0),
            resting_heart_rate REAL CHECK (resting_heart_rate >= 0),
            minutes_asleep INTEGER CHECK (minutes_asleep BETWEEN 0 AND 1440),
            spo2 REAL CHECK (spo2 BETWEEN 0 AND 100),
            skin_temperature REAL CHECK (skin_temperature >= 0),
            breathing_rate REAL CHECK (breathing_rate >= 0),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE UNIQUE INDEX health_day_one ON health_day (day, source);
        """
}
