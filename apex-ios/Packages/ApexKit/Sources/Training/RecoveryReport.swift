import Core

/// A day's recovery, as a source reports it: the day's score, the scores of the days before it, the average of the
/// last thirty days, the night's sleep and the day's strain. Percentages are whole numbers from 0 to 100.
public struct RecoveryReport: Equatable, Sendable {
    /// One day's recovery score, or nil when the source has none for that day.
    public struct Score: Equatable, Sendable {
        public let day: Day
        public let percent: Int?

        public init(day: Day, percent: Int?) {
            self.day = day
            self.percent = percent
        }
    }

    /// Oldest first, ending on the day asked for.
    public let days: [Score]
    public let thirtyDayAverage: Int?
    public let sleep: Int?
    /// How hard the day has been on the body so far, on the scale the source states it in (one decimal: "6.2").
    /// Shown as given, never compared with another source's.
    public let strain: Double?

    public init(days: [Score], thirtyDayAverage: Int?, sleep: Int?, strain: Double?) {
        self.days = days
        self.thirtyDayAverage = thirtyDayAverage
        self.sleep = sleep
        self.strain = strain
    }
}
