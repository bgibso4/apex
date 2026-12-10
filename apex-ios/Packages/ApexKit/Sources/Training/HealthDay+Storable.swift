extension HealthDay {
    /// This day with each number `health_day`'s checks would refuse taken out (`Migrations+HealthDays.swift`, which
    /// these ranges must match): recovery, sleep and SpO2 0 to 100, strain WHOOP's 0 to 21, time asleep no more
    /// than a day, the rest no less than nothing; a number that is not finite is none. A save that met one would
    /// fail whole, and WHOOP's next update, reading the same days, again.
    public var storable: Self {
        var day = self
        day.recovery = Self.within(recovery, 0...100)
        day.sleep = Self.within(sleep, 0...100)
        day.strain = Self.within(strain, 0...21)
        day.hrv = Self.within(hrv, Self.noLessThanNothing)
        day.restingHeartRate = Self.within(restingHeartRate, Self.noLessThanNothing)
        day.minutesAsleep = Self.within(minutesAsleep, 0...1_440)
        day.spo2 = Self.within(spo2, 0...100)
        day.skinTemperature = Self.within(skinTemperature, Self.noLessThanNothing)
        day.breathingRate = Self.within(breathingRate, Self.noLessThanNothing)
        return day
    }

    private static let noLessThanNothing = 0.0...Double.greatestFiniteMagnitude

    private static func within<Number: Comparable>(_ value: Number?, _ range: ClosedRange<Number>) -> Number? {
        value.flatMap { range.contains($0) ? $0 : nil }
    }
}
