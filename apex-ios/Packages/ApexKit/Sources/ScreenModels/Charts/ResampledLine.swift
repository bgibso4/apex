/// A chart's line read at even steps: where it starts and ends across the plot, and its height at each of `count`
/// steps between, so every line has the same count of heights and one range's line can morph into another's point by
/// point (from the charts spike, docs/decisions/2026-12-02-charts). Places are parts of the plot, 0 to 1 each way, the
/// height from the foot. No renderer's type is in it.
public nonisolated struct ResampledLine: Equatable, Sendable {
    public static let count = 48

    public let start: Double
    public let end: Double
    /// `count` heights, or none when there is no line.
    public let heights: [Double]

    /// `points` from left to right; none is no line. Points all at one place across are a level line of no width there:
    /// a chart that shows a lone point widens it first, each in its own way (`SparkChart` across its slot,
    /// `TileLineChart` across the tile).
    public init(_ points: [(across: Double, height: Double)]) {
        start = points.first?.across ?? 0
        end = points.last?.across ?? 1
        guard let first = points.first, let last = points.last, last.across > first.across else {
            heights = points.first.map { Array(repeating: $0.height, count: Self.count) } ?? []
            return
        }
        heights = (0..<Self.count).map { step in
            let across = first.across + (last.across - first.across) * Double(step) / Double(Self.count - 1)
            let after = points.firstIndex { $0.across >= across } ?? points.count - 1
            guard after > 0 else { return first.height }
            let (from, upTo) = (points[after - 1], points[after])
            let share = upTo.across > from.across ? (across - from.across) / (upTo.across - from.across) : 1
            return from.height + (upTo.height - from.height) * share
        }
    }
}
