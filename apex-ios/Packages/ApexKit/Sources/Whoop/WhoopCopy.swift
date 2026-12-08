import Core
import Training

/// The phone's copy of what WHOOP has read, day by day, as `RecoverySource` reports it.
struct WhoopCopy: Equatable, Sendable {
    var days: [Day: WhoopReading] = [:]

    /// The thirty days the average is of, `day` among them.
    static let averageDays = 30

    /// `day` and the `count - 1` days before it. Nil when the copy has nothing for `day` itself.
    func report(on day: Day, days count: Int) -> RecoveryReport? {
        guard let today = days[day] else { return nil }
        let scores = (0..<max(count, 1)).reversed().map { back in
            let earlier = day.adding(days: -back)
            return RecoveryReport.Score(day: earlier, percent: days[earlier]?.recovery)
        }
        let month = (0..<Self.averageDays).compactMap { days[day.adding(days: -$0)]?.recovery }
        let average = month.isEmpty ? nil : Int((Double(month.reduce(0, +)) / Double(month.count)).rounded())
        return RecoveryReport(days: scores, thirtyDayAverage: average, sleep: today.sleep, strain: today.strain)
    }
}
