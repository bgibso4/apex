import SwiftUI

/// A chart's line as a shape that morphs: where it starts and ends across the plot, and its heights at even steps
/// between (`SampledLine`), all three animatable, so 6M to 1Y moves the line it has and never swaps it for another.
/// Its points are parts of the plot, 0 to 1 each way, the height from the foot.
nonisolated struct PlottedLine: Shape {
    private var start: Double
    private var end: Double
    private var heights: SampledLine
    /// The area under the line down to the foot, where false is the line alone.
    private let isArea: Bool

    /// `points` from left to right; none draws nothing.
    init(_ points: [(across: Double, height: Double)], isArea: Bool = false) {
        self.isArea = isArea
        start = points.first?.across ?? 0
        end = points.last?.across ?? 1
        guard let first = points.first, let last = points.last, last.across > first.across else {
            // One point, or points all at one place across: a level line. None: no line.
            let level = points.first.map { Array(repeating: $0.height, count: SampledLine.count) }
            heights = SampledLine(values: level ?? [])
            return
        }
        heights = SampledLine(
            values: (0..<SampledLine.count).map { step in
                let across = first.across + (last.across - first.across) * Double(step) / Double(SampledLine.count - 1)
                let after = points.firstIndex { $0.across >= across } ?? points.count - 1
                guard after > 0 else { return first.height }
                let (from, upTo) = (points[after - 1], points[after])
                let share = upTo.across > from.across ? (across - from.across) / (upTo.across - from.across) : 1
                return from.height + (upTo.height - from.height) * share
            }
        )
    }

    var animatableData: AnimatablePair<AnimatablePair<Double, Double>, SampledLine> {
        get { AnimatablePair(AnimatablePair(start, end), heights) }
        set {
            start = newValue.first.first
            end = newValue.first.second
            heights = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let steps = max(heights.values.count - 1, 1)
        let points = heights.values.enumerated().map { step, height in
            CGPoint(
                x: rect.width * (start + (end - start) * Double(step) / Double(steps)),
                y: rect.height * (1 - height)
            )
        }
        return Path { path in
            guard let first = points.first, let last = points.last else { return }
            path.move(to: first)
            path.addLines(Array(points.dropFirst()))
            if isArea {
                path.addLine(to: CGPoint(x: last.x, y: rect.maxY))
                path.addLine(to: CGPoint(x: first.x, y: rect.maxY))
                path.closeSubpath()
            }
        }
    }
}
