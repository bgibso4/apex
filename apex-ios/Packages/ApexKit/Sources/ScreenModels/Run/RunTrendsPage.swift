import Core
import Foundation
import Training

/// Trends, a page of its chip (plan 2026-12-03-run-tab, PR 3; the demo's Trends): the range between the arrows,
/// the caption ("Averages", or the picked week's), and the five graphs over the page's weeks: Distance / week,
/// Runs / week, Pace, Pain during and Pain after. A week is seven days ending on today, or a whole number of weeks
/// before it (as the tab's tiles; NEEDS BEN: not the program's weeks).
public nonisolated struct RunTrendsPage: Equatable, Sendable {
    /// "May 13 – Nov 11", or on Program the program's name.
    public let label: String
    public let canGoBack: Bool
    public let canGoForward: Bool
    /// "Averages", or "Week of Aug 10" while a week is picked.
    public let caption: String
    public let isPicked: Bool
    public let graphs: [RunGraph]
    /// The weeks shown: the drag finds the week under the finger by them.
    public let weeks: Int
    /// Which of the chip's pages, 0 the latest; the one asked for when there is one.
    let index: Int

    /// Of `runs`, newest first, and the program runs Progress reads (Program's pages), on `chip`'s page `index`,
    /// with `picked` the week a finger is on (0 the first shown).
    init(
        runs: [LoggedRun],
        programRuns: [ProgressRun],
        chip: ProgressChip,
        index: Int,
        picked: Int?,
        today: Day,
        measures: Measures
    ) {
        let periods = ProgressPeriod.periods(of: chip, today: today, since: runs.last?.day, runs: programRuns)
        self.index = min(max(index, 0), periods.count - 1)
        let period = periods[self.index]
        label = period.label
        canGoBack = self.index + 1 < periods.count
        canGoForward = self.index > 0

        // The last week ending on or before the page's last day, and as many before it as end in the page (6M and
        // 1Y: their 26 and 52).
        let lastDay = min(period.days.upperBound, today)
        let last = today.adding(days: -7 * ((today.days(since: lastDay) + 6) / 7))
        let ending = last >= period.days.lowerBound ? last.days(since: period.days.lowerBound) / 7 + 1 : 1
        let weeks = min(ending, chip.span.map { ($0 + 1) / 7 } ?? ending)
        self.weeks = weeks
        let trend = RunTrend(runs: runs, weeks: weeks, endingOn: last, measures: measures)

        let picked = picked.flatMap { (0..<weeks).contains($0) ? $0 : nil }
        isPicked = picked != nil
        let start = { (week: Int) in last.adding(days: -7 * (weeks - 1 - week) - 6) }
        caption =
            picked.map { week in
                let first = start(week)
                return "Week of \(first.monthAndDay)" + (first.year == today.year ? "" : ", \(first.year)")
            } ?? "Averages"

        let graphs = Graphs(trend: trend, picked: picked, months: Self.months(last: last, weeks: weeks))
        self.graphs = [graphs.distance, graphs.count, graphs.pace, graphs.pain(after: false), graphs.pain(after: true)]
    }

    /// The week under a finger `along` the graph (0 at its left, 1 at its right), kept to the weeks shown: the
    /// demo's `floor(x / width * weeks)`, clamped (8a).
    package func week(at along: Double) -> Int {
        min(max(Int((along * Double(weeks)).rounded(.down)), 0), max(weeks - 1, 0))
    }

    /// A month's name at the week it begins in, by the week's last day: none closer than three weeks to the next,
    /// and every second past 30 weeks, every third past 60 (the demo's).
    package static func months(last: Day, weeks: Int) -> [RunChart.MonthLabel] {
        let ends = (0..<weeks).map { last.adding(days: -7 * (weeks - 1 - $0)) }
        let starts = ends.indices.filter { $0 == 0 || Month(containing: ends[$0]) != Month(containing: ends[$0 - 1]) }
        let step = weeks > 60 ? 3 : weeks > 30 ? 2 : 1
        return starts.enumerated()
            .filter { place, week in
                (place + 1 >= starts.count || starts[place + 1] - week >= 3) && place.isMultiple(of: step)
            }
            .map { _, week in
                RunChart.MonthLabel(along: (Double(week) + 0.5) / Double(weeks), text: ends[week].shortMonth)
            }
    }
}

/// The five graphs of a page's trend.
private nonisolated struct Graphs {
    let trend: RunTrend
    let picked: Int?
    let months: [RunChart.MonthLabel]

    /// The picked week, in `trend.all`.
    private var week: Int? { picked.map { trend.all.count - trend.weeks + $0 } }

    var distance: RunGraph {
        let top = trend.distanceTop
        let value =
            week.map { RunTrend.onePlace(trend.distances[$0] ?? 0) }
            ?? trend.average(of: trend.distances, emptyIsZero: true).map(RunTrend.onePlace)
        return graph(
            "Distance / week",
            value: value,
            unit: trend.measures.distanceUnit,
            legend: Self.eachWeek,
            chart: marked(
                trend.chart(.bars, values: trend.distances, hasRun: true) { $0 / top },
                ticks: [0, top / 2, top].map { Tick(level: $0 / top, text: Self.trimmed($0)) }))
    }

    var count: RunGraph {
        let top = trend.countTop
        let value =
            week.map { "\(trend.all[$0].runs)" }
            ?? trend.average(of: trend.counts, emptyIsZero: true).map(RunTrend.onePlace)
        return graph(
            "Runs / week",
            value: value,
            unit: nil,
            legend: nil,
            chart: marked(
                trend.chart(.bars, values: trend.counts, hasRun: true) { $0 / top },
                ticks: (0...Int(top)).map { Tick(level: Double($0) / top, text: "\($0)") }))
    }

    var pace: RunGraph {
        let scale = trend.paceScale
        let clock = { (seconds: Double) in trend.measures.pace(seconds: seconds, meters: trend.perUnit) }
        let value = week.map { trend.paces[$0].flatMap(clock) ?? "–" } ?? trend.average(of: trend.paces).flatMap(clock)
        let middle = (scale.lowerBound + scale.upperBound) / 2
        return graph(
            "Pace",
            value: value,
            unit: trend.measures.paceUnit,
            legend: Self.eachWeek,
            chart: marked(
                trend.chart(.dots, values: trend.paces, level: trend.paceLevel),
                ticks: [scale.upperBound, middle, scale.lowerBound].map {
                    Tick(level: trend.paceLevel($0), text: clock($0) ?? "")
                }))
    }

    /// Pain during, or with `after` Pain after: a dot a week and its 4-week line, on one scale for both (27c).
    func pain(after: Bool) -> RunGraph {
        let top = trend.painTop
        let values = after ? trend.painsAfter : trend.painsDuring
        let value = week.map { values[$0].map(Self.trimmed) ?? "–" } ?? trend.average(of: values).map(RunTrend.onePlace)
        return graph(
            after ? "Pain after" : "Pain during",
            value: value,
            unit: nil,
            legend: after ? nil : "each run",
            chart: marked(
                trend.chart(.dots, values: values) { $0 / top },
                ticks: [0, top / 2, top].map { Tick(level: $0 / top, text: Self.trimmed($0)) }))
    }

    private typealias Tick = RunChart.Tick

    /// The key's word for a mark a week.
    private static let eachWeek = "each week"

    private func graph(_ title: String, value: String?, unit: String?, legend: String?, chart: RunChart) -> RunGraph {
        RunGraph(title: title, value: value ?? "–", unit: unit, chart: chart, legend: legend)
    }

    /// `chart` with its y-axis `ticks`, the page's months and the picked week.
    private func marked(_ chart: RunChart, ticks: [Tick]) -> RunChart {
        var chart = chart
        chart.ticks = ticks
        chart.months = months
        chart.picked = picked
        return chart
    }

    /// "4.5", "6": a scale's step or a week's pain, with a decimal only when it has one.
    static func trimmed(_ value: Double) -> String {
        value.formatted(.number.locale(.english).precision(.fractionLength(0...1)))
    }
}
