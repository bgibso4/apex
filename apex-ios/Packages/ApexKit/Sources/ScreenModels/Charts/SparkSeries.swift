/// A Progress training tile's line (Avg RPE), as its chart is given it: a point for each week or month that has a
/// number, on the tile's own scale, and the dashed average (progress-decisions 20b, Locked: "A line, 5–10 scale,
/// styled with the bar tiles"). No renderer's type is in it.
public nonisolated struct SparkSeries: Equatable, Sendable {
    public struct Point: Equatable, Sendable {
        /// Which of `slots` it is in, from 0: a slot with no point breaks the line.
        public let slot: Int
        /// From 0 at the scale's foot to 1 at its top.
        public let level: Double
        public let kind: WeeklyBars.Kind
    }

    /// How many slots the chart has, the bar tiles' spacing.
    public let slots: Int
    public let points: [Point]
    /// Where the dashed line sits, from 0 to 1. Nil with nothing to average.
    public let average: Double?

    package init(_ values: [(value: Double?, kind: WeeklyBars.Kind)], average: Double?, scale: ClosedRange<Double>) {
        func placed(_ value: Double) -> Double {
            min(max((value - scale.lowerBound) / (scale.upperBound - scale.lowerBound), 0), 1)
        }
        slots = values.count
        points = values.enumerated().compactMap { slot, entry in
            entry.value.map { Point(slot: slot, level: placed($0), kind: entry.kind) }
        }
        self.average = average.map(placed)
    }
}
