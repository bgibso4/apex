import Core
import Foundation
import Training

/// The weeks a Run trend is drawn over: the ones shown, the last ending on today or a whole number of weeks before
/// it, and the three before them that the 4-week average reaches back into (26a). The tab's tiles use it over the
/// 12 weeks ending today; Trends over its page's. Its values and scales are the tiles' and Trends' both.
nonisolated struct RunTrend {
    /// Every week counted, oldest first: the three before the shown ones, then the shown.
    let all: [RunWeek]
    let measures: Measures
    /// The weeks shown, the last of `all`.
    let weeks: Int

    /// A 4-week average needs the three weeks before the first shown.
    private static let before = 3
    /// The pace every pace scale reaches: 10:00 a unit (the demo's 600 s).
    static let paceAnchor: Double = 600

    init(runs: [LoggedRun], weeks: Int, endingOn last: Day, measures: Measures) {
        all = RunWeek.weeks(of: runs, count: weeks + Self.before, endingOn: last)
        self.measures = measures
        self.weeks = weeks
        let perUnit = Measures.meters(1, in: measures.units.distance)
        let shown = all.suffix(weeks).compactMap { $0.secondsPerMeter.map { $0 * perUnit } } + [Self.paceAnchor]
        let low = ((shown.min() ?? Self.paceAnchor) / 60).rounded(.down) * 60
        let high = max(low + 120, ((shown.max() ?? Self.paceAnchor) / 60).rounded(.up) * 60)
        paceScale = low...high
    }

    /// The last week shown.
    var lastWeek: RunWeek { all.last ?? RunWeek() }

    /// Distance a week, in the Distance setting's unit.
    var distances: [Double?] { all.map { measures.distanceValue($0.meters) } }
    /// Runs a week.
    var counts: [Double?] { all.map { Double($0.runs) } }
    /// Pace a week, in seconds a unit of the Distance setting; nil with no run.
    var paces: [Double?] {
        let perUnit = self.perUnit
        return all.map { $0.secondsPerMeter.map { $0 * perUnit } }
    }
    var painsDuring: [Double?] { all.map(\.painDuring) }
    var painsAfter: [Double?] { all.map(\.painAfter) }

    /// A unit of the Distance setting, in meters.
    var perUnit: Double { Measures.meters(1, in: measures.units.distance) }

    /// Distance's scale top: the most in a shown week, up to a multiple of 3, and at least 3.
    var distanceTop: Double { Self.top(of: shown(distances).compactMap(\.self), step: 3, least: 3) }
    /// Runs' scale top: the most in a shown week, at least 2.
    var countTop: Double { max(2, shown(counts).compactMap(\.self).max() ?? 0) }
    /// Pace's scale, fastest to slowest: whole minutes, at least two apart, reaching 10:00 (the demo's). Worked out
    /// once: every pace's level reads it.
    let paceScale: ClosedRange<Double>
    /// Pain's scale top, During's and After's: even, at least 6.
    var painTop: Double {
        Self.top(of: (shown(painsDuring) + shown(painsAfter)).compactMap(\.self), step: 2, least: 6)
    }

    /// Where `pace` sits on `paceScale`: faster is higher.
    func paceLevel(_ pace: Double) -> Double {
        (paceScale.upperBound - pace) / (paceScale.upperBound - paceScale.lowerBound)
    }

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
