import Foundation

/// One of Training's four tiles (progress-decisions, Locked "Training tiles"): its range average as the big
/// number, what this week has so far under its chart, and the chart's values.
public nonisolated struct TrainingTile: Equatable, Sendable, Identifiable {
    public enum Chart: Equatable, Sendable {
        case bars(WeeklyBars)
        case spark(SparkSeries)
    }

    /// "Sets / week".
    public let title: String
    /// "67", "4.8", "5 h 00"; "–" with no training week to average.
    public let value: String
    /// "avg", "avg of 5".
    public let unit: String
    /// "This week 29 so far", "Last week 71". Nil with no week to say.
    public let line: String?
    public let chart: Chart

    public var id: String { title }

    /// The four tiles of `slots`, the page's chart slots, with `average` over its training weeks and `week`, the
    /// week under way or else the page's last. `planned` is the sessions a week of the program.
    static func tiles(slots: [TrainingWeek], average: TrainingWeek?, week: TrainingWeek?, planned: Int?) -> [Self] {
        let isUnderWay = week?.kind == .underWay
        func line(_ value: (TrainingWeek) -> String, soFar: Bool = true) -> String? {
            week.map { "\(isUnderWay ? "This" : "Last") week \(value($0))\(isUnderWay && soFar ? " so far" : "")" }
        }
        func bars(_ value: (TrainingWeek) -> Double) -> Chart {
            .bars(WeeklyBars(slots.map { (value($0), $0.kind) }, average: average.map(value)))
        }
        let ofPlanned = planned.map { " of \($0)" } ?? ""
        let spark = SparkSeries(slots.map { ($0.rpe, $0.kind) }, average: average?.rpe, scale: rpeScale)
        return [
            Self(
                title: "Sets / week",
                value: average.map { whole($0.sets) } ?? none,
                unit: "avg",
                line: line { whole($0.sets) },
                chart: bars(\.sets)
            ),
            Self(
                title: "Sessions / week",
                value: average.map { tenths($0.sessions) } ?? none,
                unit: "avg\(ofPlanned)",
                line: line { "\(whole($0.sessions))\(ofPlanned)" },
                chart: bars(\.sessions)
            ),
            Self(
                title: "Avg RPE",
                value: average?.rpe.map(tenths) ?? none,
                unit: "avg",
                line: line({ $0.rpe.map(tenths) ?? none }, soFar: false),
                chart: .spark(spark)
            ),
            Self(
                title: "Time / week",
                value: average.map { time($0.minutes) } ?? none,
                unit: "avg",
                line: line { time($0.minutes) },
                chart: bars(\.minutes)
            ),
        ]
    }

    /// A number that is not known, as the demo writes it.
    static let none = "–"
    /// Avg RPE's scale (20b, Locked: "scale 5–10 so the lowest weeks sit off the axis").
    private static let rpeScale = 5.0...10.0

    private static func whole(_ value: Double) -> String { "\(Int(value.rounded()))" }

    private static func tenths(_ value: Double) -> String {
        value.formatted(.number.locale(.english).precision(.fractionLength(1)))
    }

    /// "5 h 00", "0 h 54".
    private static func time(_ minutes: Double) -> String {
        let whole = Int(minutes.rounded())
        return "\(whole / 60) h \(whole % 60 < 10 ? "0" : "")\(whole % 60)"
    }
}
