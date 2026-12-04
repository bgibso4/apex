import Core
import Foundation
import Training

/// The tab's first card, the newest run (run-decisions, the tab; 6a for its bars): its day, its distance as the hero
/// with where and how long ago under it, the last eight runs' distances beside it, and Time · Pace · Pain · After.
public nonisolated struct LastRun: Equatable, Sendable {
    /// A run's bar beside the hero: as tall as its share of the longest of the eight, the newest drawn blue.
    public struct Bar: Equatable, Sendable {
        /// From 0 to 1 of the bars' height, never under the stub every run keeps (the demo's 3 of 44 pt).
        public let height: Double
        public let isNewest: Bool
    }

    /// The run's: a new newest run fades in on the card (motion u3, u4).
    public let id: UUID
    /// "Tue, Aug 18".
    public let date: String
    /// "3.4", and its unit, "mi".
    public let distance: String
    public let unit: String
    /// "Treadmill · 2 days ago".
    public let line: String
    /// The last eight runs, oldest first, the newest last.
    public let bars: [Bar]
    /// "32:00".
    public let time: String
    /// "9:25 /mi".
    public let pace: String
    /// "2"; "–" when not given.
    public let pain: String
    /// "3"; nil when not given, and After is left out.
    public let after: String?

    /// How many runs the bars show (6a).
    private static let barCount = 8
    /// The shortest bar, as a share of the bars' height: the demo's 3 pt of 44.
    private static let stub = 3.0 / 44

    /// The first of `runs` (newest first), with the bars of the first eight, on `today`; nil with none.
    init?(_ runs: [LoggedRun], today: Day, measures: Measures) {
        guard let run = runs.first else { return nil }
        id = run.id
        date = run.day.weekdayMonthAndDay
        distance = measures.distance(run.meters)
        unit = measures.distanceUnit
        line = "\(run.whereWords) · \(Self.ago(run.day, today: today))"
        let eight = runs.prefix(Self.barCount).reversed()
        let longest = eight.map(\.meters).max() ?? 1
        bars = eight.map { Bar(height: max(Self.stub, $0.meters / longest), isNewest: $0.id == run.id) }
        time = LiveWorkoutModel.clock(TimeInterval(run.seconds))
        pace = measures.paceWithUnit(seconds: Double(run.seconds), meters: run.meters) ?? "–"
        pain = run.painDuring.map(String.init) ?? "–"
        after = run.painAfter.map(String.init)
    }

    /// "Today", "Yesterday", "2 days ago": by calendar days.
    private static func ago(_ day: Day, today: Day) -> String {
        switch today.days(since: day) {
        case ...0: "Today"
        case 1: "Yesterday"
        case let days: "\(days) days ago"
        }
    }
}
