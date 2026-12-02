/// A Progress training tile's line (Avg RPE), as its chart is given it: a point for each week or month that has a
/// number, on the tile's own scale, and the dashed average (progress-decisions 20b, Locked: "A line, 5–10 scale,
/// styled with the bar tiles"). No renderer's type is in it.
public nonisolated struct SparkSeries: Equatable, Sendable {
    public struct Point: Equatable, Sendable {
        /// Which of `slots` it is in, from 0. A slot with no number has no point, and the line runs on past it.
        public let slot: Int
        /// From 0 at the scale's foot to 1 at its top.
        public let level: Double
    }

    /// How many slots the chart has, the bar tiles' spacing.
    public let slots: Int
    public let points: [Point]
    /// Where the dashed line sits, from 0 to 1. Nil with nothing to average.
    public let average: Double?

    package init(_ values: [Double?], average: Double?, scale: ClosedRange<Double>) {
        func placed(_ value: Double) -> Double {
            min(max((value - scale.lowerBound) / (scale.upperBound - scale.lowerBound), 0), 1)
        }
        slots = values.count
        points = values.enumerated().compactMap { slot, value in
            value.map { Point(slot: slot, level: placed($0)) }
        }
        self.average = average.map(placed)
    }
}
