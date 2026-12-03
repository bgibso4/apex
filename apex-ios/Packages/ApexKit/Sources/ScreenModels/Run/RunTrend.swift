import Core
import Foundation
import Training

/// The weeks a Run trend is drawn over: the ones shown, ending on today, and the three before them that the
/// 4-week average reaches back into (26a). The tab's tiles use it over 12 weeks; Trends over its range.
nonisolated struct RunTrend {
    /// Every week counted, oldest first: the three before the shown ones, then the shown.
    let all: [RunWeek]
    let measures: Measures
    private let weeks: Int

    /// A 4-week average needs the three weeks before the first shown.
    private static let before = 3
    /// The pace every pace scale reaches: 10:00 a unit (the demo's 600 s).
    static let paceAnchor: Double = 600

    init(runs: [LoggedRun], weeks: Int, today: Day, measures: Measures) {
        all = RunWeek.weeks(of: runs, count: weeks + Self.before, endingOn: today)
        self.measures = measures
        self.weeks = weeks
    }

    /// The week ending today.
    var lastWeek: RunWeek { all.last ?? RunWeek() }

    /// The shown weeks' part of `values`, a value a week of `all`.
    func shown(_ values: [Double?]) -> [Double?] { Array(values.suffix(weeks)) }

    /// The mean over the shown weeks of those with a value; with `emptyIsZero`, a week with no run counts as 0
    /// (distance and runs a week), as it does in the demo's averages.
    func average(of values: [Double?], emptyIsZero: Bool = false) -> Double? {
        let counted = zip(all, values).suffix(weeks).compactMap { week, value in
            emptyIsZero || week.runs > 0 ? value : nil
        }
        return RunWeek.mean(counted)
    }

    /// The graph of `values` (a value a week of `all`) marked as `marks`, with its 4-week average line. With
    /// `hasRun`, a week with no run has no mark though its value is 0.
    func chart(
        _ marks: RunChart.Marks, values: [Double?], hasRun: Bool = false, level: (Double) -> Double
    ) -> RunChart {
        let marked = zip(all, values).map { week, value in hasRun && week.runs == 0 ? nil : value }
        return RunChart(
            marks: marks,
            values: shown(marked),
            averages: [shown(RunWeek.fourWeekAverage(values))],
            level: level)
    }

    /// A graph of lines only: each the 4-week average of its values.
    func chart(lines: [[Double?]], level: (Double) -> Double) -> RunChart {
        RunChart(marks: .none, values: [], averages: lines.map { shown(RunWeek.fourWeekAverage($0)) }, level: level)
    }

    /// A scale's top: the most of `values` up to the next multiple of `step`, and at least `least`.
    static func top(of values: [Double], step: Double, least: Double) -> Double {
        max(least, ((values.max() ?? 0) / step).rounded(.up) * step)
    }

    /// "3.5": a trend's number, to one decimal.
    static func onePlace(_ value: Double) -> String {
        value.formatted(.number.locale(.english).precision(.fractionLength(1)))
    }
}
