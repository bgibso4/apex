import Core

/// A lift's est. 1RM across a page of Progress, as its tile's chart is given it: each session placed from 0 to 1
/// across the page's days and from 0 to 1 up its values (plan 2026-12-02-progress, rule 21; progress-decisions
/// 11c, turn 12). No renderer's type is in it.
public nonisolated struct TrendLine: Equatable, Sendable {
    public struct Point: Equatable, Sendable {
        /// From 0 at the page's first day to 1 at its last.
        public let along: Double
        /// From 0 at the chart's foot to 1 at its top.
        public let level: Double

        package init(along: Double, level: Double) {
            self.along = along
            self.level = level
        }
    }

    public let points: [Point]

    /// From this many sessions the line is a rolling median of three; under it the values are joined as they are
    /// (turn 12: "8 is a starting value to tune on device (build: keep it a single constant)").
    static let smoothingThreshold = 8
    /// The room left above the most and under the least, as a share of the height.
    private static let spare = 0.15

    /// `sessions` in the order done, each on a day of `days`.
    package init(_ sessions: [(day: Day, value: Double)], over days: ClosedRange<Day>) {
        let values = Self.smoothed(sessions.map(\.value))
        let low = values.min() ?? 0
        let reach = (values.max() ?? 0) - low
        let length = days.upperBound.days(since: days.lowerBound)
        points = zip(sessions, values).map { session, value in
            Point(
                along: length == 0 ? 0.5 : Double(session.day.days(since: days.lowerBound)) / Double(length),
                level: reach == 0 ? 0.5 : Self.spare + (value - low) / reach * (1 - 2 * Self.spare)
            )
        }
    }

    /// The line's values: as they are under `smoothingThreshold` sessions; from it, each as the median of itself
    /// and its two neighbours, the first and the last as they are. Exercise detail's graph draws the same line.
    static func smoothed(_ values: [Double]) -> [Double] {
        guard values.count >= smoothingThreshold else { return values }
        return values.indices.map { index in
            guard index > 0, index < values.count - 1 else { return values[index] }
            return values[(index - 1)...(index + 1)].sorted()[1]
        }
    }
}
