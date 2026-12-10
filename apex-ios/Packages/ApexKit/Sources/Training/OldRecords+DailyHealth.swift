extension OldRecords {
    /// A row of `daily_health`: one day of a wearable's numbers (Ben, 2026-12-09, pick 1B: all nine come over).
    public struct DailyHealth: Sendable {
        /// The day, `2026-08-03`: the UTC date of the night it began, which for an evening bedtime is the morning.
        public var date: String
        /// `whoop`.
        public var source: String
        public var recovery: Double?
        public var sleep: Double?
        public var strain: Double?
        /// `hrv_rmssd`, milliseconds.
        public var hrv: Double?
        /// `resting_hr`, beats per minute.
        public var restingHeartRate: Double?
        /// `sleep_duration_min`.
        public var minutesAsleep: Int?
        public var spo2: Double?
        /// `skin_temp_celsius`.
        public var skinTemperature: Double?
        /// `respiratory_rate`, breaths a minute.
        public var breathingRate: Double?

        public init(
            date: String,
            source: String,
            recovery: Double? = nil,
            sleep: Double? = nil,
            strain: Double? = nil,
            hrv: Double? = nil,
            restingHeartRate: Double? = nil,
            minutesAsleep: Int? = nil,
            spo2: Double? = nil,
            skinTemperature: Double? = nil,
            breathingRate: Double? = nil
        ) {
            self.date = date
            self.source = source
            self.recovery = recovery
            self.sleep = sleep
            self.strain = strain
            self.hrv = hrv
            self.restingHeartRate = restingHeartRate
            self.minutesAsleep = minutesAsleep
            self.spo2 = spo2
            self.skinTemperature = skinTemperature
            self.breathingRate = breathingRate
        }
    }
}
