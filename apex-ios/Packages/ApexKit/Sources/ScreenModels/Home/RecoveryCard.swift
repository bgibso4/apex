import Core
import Foundation
import Training

/// Home's Recovery card: today's score, the thirty-day average beside it, the seven days' bars with today's lit,
/// and the night's sleep and the day's strain under a hairline, the source named at the right.
/// Design: home-decisions, the Locked table ("Recovery widget": 6a; two colours only; "Identical 6a in every Home
/// state"); the Home demo (design/export/app/home.dc.html). While a wearable is connected and has no number for
/// today yet, the card waits (`waiting(source:today:)`, Ben, 2026-12-10): there on Home, nothing popping in.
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
    /// No number yet: every number is "–", drawn dim, and the bars are empty.
    public let isWaiting: Bool

    /// The bars Home draws: today and the six days before it.
    static let days = 7

    /// What stands for a number not here yet: the en dash, the mark the app's other screens write inline for a
    /// number not given (a pain, a pace).
    static let noNumber = "–"

    /// The card while `source` is connected and has no number for `today` yet: every line a full card has, each
    /// number "–", so the card is as tall as the one that replaces it and nothing moves when the reading arrives.
    static func waiting(source: String, today: Day) -> Self {
        Self(
            score: noNumber,
            average: "30-day avg \(noNumber)",
            bars: (0..<days).reversed().map { back in
                let day = today.adding(days: -back)
                return Bar(letter: day.weekday.letter, fill: 0, isToday: day == today)
            },
            sleep: noNumber,
            strain: noNumber,
            source: source,
            isWaiting: true
        )
    }

    private init(
        score: String, average: String?, bars: [Bar], sleep: String?, strain: String?, source: String, isWaiting: Bool
    ) {
        self.score = score
        self.average = average
        self.bars = bars
        self.sleep = sleep
        self.strain = strain
        self.source = source
        self.isWaiting = isWaiting
    }

    /// The card for `report`, read from `source` for `today`. Nil when the report has no score for today: the
    /// design has no form without one, so Home leaves the card out rather than show a made-up number.
    init?(_ report: RecoveryReport, source: String, today: Day) {
        guard let last = report.days.last, last.day == today, let score = last.percent else { return nil }
        self.score = RecoveryReport.shown(percent: score)
        average = report.thirtyDayAverage.map { "30-day avg \(RecoveryReport.shown(percent: $0))" }
        bars = report.days.map { day in
            Bar(
                letter: day.day.weekday.letter,
                fill: Double(RecoveryReport.held(day.percent ?? 0)) / 100,
                isToday: day.day == today
            )
        }
        sleep = report.sleep.map(RecoveryReport.shown(percent:))
        strain = report.strain.map(RecoveryReport.shown(strain:))
        self.source = source
        isWaiting = false
    }
}
