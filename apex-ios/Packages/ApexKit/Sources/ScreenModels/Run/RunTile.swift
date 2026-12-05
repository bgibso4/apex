import Core
import Foundation
import Training

/// One of the Run tab's four trend tiles (run-decisions, the tab; the demo's Trends section): its label, the
/// average over its weeks, its graph and the line under it, over the tab's 12 weeks.
public nonisolated struct RunTile: Equatable, Sendable, Identifiable {
    /// What is under the graph.
    public enum Foot: Equatable, Sendable {
        /// "This week 3.4", "Last run 9:25".
        case line(String)
        /// Pain's key: During, solid, and After, dotted (28b).
        case legend
    }

    /// "Distance / week".
    public let title: String
    /// "3.5", "9:46", "2.5 · 2.9"; "–" with nothing to average.
    public let value: String
    /// "mi avg", "/mi avg", "avg".
    public let unit: String
    public let chart: RunChart
    public let foot: Foot

    public var id: String { title }

    /// The weeks the tab's tiles show (the label's "12 weeks").
    public static let weeks = 12

    /// The four tiles of `runs`, newest first, in the weeks ending on `today`, in the units of `measures`.
    static func tiles(of runs: [LoggedRun], today: Day, measures: Measures) -> [Self] {
        let trend = RunTrend(runs: runs, weeks: weeks, endingOn: today, measures: measures)
        return [
            distance(trend), count(trend), pace(trend, latest: runs.first), pain(trend),
        ]
    }

    /// Distance a week; a week with no run counts 0 in the average and has no bar.
    private static func distance(_ trend: RunTrend) -> Self {
        let values = trend.distances
        let top = trend.distanceTop
        return Self(
            title: "Distance / week",
            value: trend.average(of: values, emptyIsZero: true).map(trend.measures.distance(shown:)) ?? "–",
            unit: "\(trend.measures.distanceUnit) avg",
            chart: trend.chart(.bars, values: values, hasRun: true) { $0 / top },
            foot: .line("This week \(trend.measures.distance(trend.lastWeek.meters))"))
    }

    /// Runs a week; scaled to the most in a week, at least 2.
    private static func count(_ trend: RunTrend) -> Self {
        let values = trend.counts
        let top = trend.countTop
        return Self(
            title: "Runs / week",
            value: trend.average(of: values, emptyIsZero: true).map(RunTrend.onePlace) ?? "–",
            unit: "avg",
            chart: trend.chart(.bars, values: values, hasRun: true) { $0 / top },
            foot: .line("This week \(trend.lastWeek.runs)"))
    }

    /// Pace a week, in seconds a unit of the Distance setting, on `RunTrend.paceScale`: faster is higher.
    private static func pace(_ trend: RunTrend, latest: LoggedRun?) -> Self {
        let values = trend.paces
        let last = latest.flatMap { trend.measures.pace(seconds: Double($0.seconds), meters: $0.meters) }
        return Self(
            title: "Pace",
            value: trend.average(of: values).flatMap { trend.measures.pace(seconds: $0, meters: trend.perUnit) } ?? "–",
            unit: "\(trend.measures.paceUnit) avg",
            chart: trend.chart(.dots, values: values, level: trend.paceLevel),
            foot: .line("Last run \(last ?? "–")"))
    }

    /// Pain during and after: each week's mean, "during · after" averaged; the scale's top is even, at least 6.
    private static func pain(_ trend: RunTrend) -> Self {
        let during = trend.painsDuring
        let after = trend.painsAfter
        let top = trend.painTop
        let averages = [trend.average(of: during), trend.average(of: after)]
        return Self(
            title: "Pain",
            value: averages.allSatisfy { $0 == nil }
                ? "–" : averages.map { $0.map(RunTrend.onePlace) ?? "–" }.joined(separator: " · "),
            unit: "avg",
            chart: trend.chart(lines: [during, after]) { $0 / top },
            foot: .legend)
    }
}
