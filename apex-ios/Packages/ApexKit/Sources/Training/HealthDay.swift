import Core

/// One day's health as a wearable measured it, in the app's terms (Ben, 2026-12-09, pick 1B: all nine numbers the old
/// app kept). The day is the one he woke on, where he slept: a night's numbers belong to the morning after it. Any
/// number may be missing: a night the wearable could not score, or a field it did not send.
public struct HealthDay: Equatable, Sendable {
    public var day: Day
    /// Recovery, 0 to 100.
    public var recovery: Int?
    /// Sleep performance, 0 to 100.
    public var sleep: Int?
    /// The day's strain so far, on the source's own scale (WHOOP's 0 to 21).
    public var strain: Double?
    /// Heart rate variability (RMSSD), in milliseconds.
    public var hrv: Double?
    /// Resting heart rate, in beats per minute.
    public var restingHeartRate: Double?
    /// Time asleep (light, deep and REM), in minutes.
    public var minutesAsleep: Int?
    /// Blood oxygen, a percentage.
    public var spo2: Double?
    /// Skin temperature, in degrees Celsius.
    public var skinTemperature: Double?
    /// Breaths a minute while asleep.
    public var breathingRate: Double?

    public init(
        day: Day,
        recovery: Int? = nil,
        sleep: Int? = nil,
        strain: Double? = nil,
        hrv: Double? = nil,
        restingHeartRate: Double? = nil,
        minutesAsleep: Int? = nil,
        spo2: Double? = nil,
        skinTemperature: Double? = nil,
        breathingRate: Double? = nil
    ) {
        self.day = day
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
