import Core
import Foundation
import Training

/// Home's Recovery card: today's score, the thirty-day average beside it, the seven days' bars with today's lit,
/// and the night's sleep and the day's strain under a hairline, the source named at the right.
/// Design: home-decisions, the Locked table ("Recovery widget": 6a; two colours only; "Identical 6a in every Home
/// state"); the Home demo (design/export/app/home.dc.html).
public nonisolated struct RecoveryCard: Equatable, Sendable {
    /// One day's bar: its letter, how full it is from 0 to 1 (the score as a share of 100, so the bars are true to
    /// scale), and whether it is today's.
    public struct Bar: Equatable, Sendable {
        public let letter: String
        public let fill: Double
        public let isToday: Bool
    }

    /// "78%".
    public let score: String
    /// "30-day avg 68%". Nil when the source has no average.
    public let average: String?
    public let bars: [Bar]
    /// "84%".
    public let sleep: String?
    /// "6.2".
    public let strain: String?
    /// "Whoop".
    public let source: String

    /// The bars Home draws: today and the six days before it.
    static let days = 7

    private static let english = Locale(identifier: "en_US")

    /// The card for `report`, read from `source` for `today`. Nil when the report has no score for today: the
    /// design has no form without one, so Home leaves the card out rather than show a made-up number.
    init?(_ report: RecoveryReport, source: String, today: Day) {
        guard let last = report.days.last, last.day == today, let score = last.percent else { return nil }
        self.score = "\(score)%"
        average = report.thirtyDayAverage.map { "30-day avg \($0)%" }
        bars = report.days.map { day in
            Bar(
                letter: day.day.weekday.letter,
                fill: Double(min(max(day.percent ?? 0, 0), 100)) / 100,
                isToday: day.day == today
            )
        }
        sleep = report.sleep.map { "\($0)%" }
        strain = report.strain.map { $0.formatted(.number.precision(.fractionLength(1)).locale(Self.english)) }
        self.source = source
    }
}
