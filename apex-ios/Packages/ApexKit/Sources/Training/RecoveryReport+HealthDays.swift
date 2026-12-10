import Core

extension RecoveryReport {
    /// The days the thirty-day average is of, the day asked for among them.
    public static let averageDays = 30

    /// `day`'s report from the saved days: `day` and the `count - 1` days before it, oldest first, the average of
    /// the scored days of the thirty ending on it, and its sleep and strain. Nil when nothing is saved for `day`.
    /// `saved` needs to reach back `max(count, averageDays) - 1` days.
    public init?(on day: Day, days count: Int, from saved: [HealthDay]) {
        let byDay = Dictionary(saved.map { ($0.day, $0) }) { _, later in later }
        guard let today = byDay[day] else { return nil }
        let scores = (0..<max(count, 1)).reversed().map { back in
            let earlier = day.adding(days: -back)
            return Score(day: earlier, percent: byDay[earlier]?.recovery)
        }
        let month = (0..<Self.averageDays).compactMap { byDay[day.adding(days: -$0)]?.recovery }
        let average = month.isEmpty ? nil : Int((Double(month.reduce(0, +)) / Double(month.count)).rounded())
        self.init(days: scores, thirtyDayAverage: average, sleep: today.sleep, strain: today.strain)
    }
}
