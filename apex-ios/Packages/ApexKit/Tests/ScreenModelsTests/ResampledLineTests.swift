import ScreenModels
import Testing

/// A chart's line read at even steps, so one range's line can morph into another's (plan 2026-12-02-progress, 12c).
struct ResampledLineTests {
    private func rounded(_ values: [Double]) -> [Double] { values.map { ($0 * 1000).rounded() / 1000 } }

    /// Two points: the ends are theirs, and the heights rise evenly between them.
    @Test func twoPointsAreJoinedEvenly() {
        let line = ResampledLine([(across: 0.2, height: 0), (across: 0.8, height: 1)])

        #expect(line.start == 0.2)
        #expect(line.end == 0.8)
        #expect(line.heights.count == ResampledLine.count)
        #expect(line.heights.first == 0)
        #expect(line.heights.last == 1)
        #expect(rounded([line.heights[1]]) == rounded([1 / Double(ResampledLine.count - 1)]))
    }

    /// One point is a level line of no width at its height: a chart widens a lone point before it gets here.
    @Test func onePointIsALevelLineOfNoWidth() {
        let line = ResampledLine([(across: 0.5, height: 0.3)])

        #expect(line.start == 0.5)
        #expect(line.end == 0.5)
        #expect(line.heights == Array(repeating: 0.3, count: ResampledLine.count))
    }

    /// No points: no heights, so nothing is drawn.
    @Test func noPointsIsNoLine() {
        let line = ResampledLine([])

        #expect(line.heights.isEmpty)
        #expect(line.start == 0)
        #expect(line.end == 1)
    }

    /// Points at uneven places across: each step is read off the segment it falls in, not off the points' order.
    @Test func unevenPointsAreReadWhereEachStepFalls() {
        let points = [(across: 0.0, height: 0.0), (across: 0.1, height: 1.0), (across: 1.0, height: 0.1)]
        let line = ResampledLine(points)
        let step = 1 / Double(ResampledLine.count - 1)

        // The second step (about 0.021 across) is a fifth of the way up the steep first segment.
        #expect(rounded([line.heights[1]]) == rounded([step / 0.1]))
        // A step in the long second segment is read off it, by how far along it the step is.
        let middle = 26  // 26 / 47 is about 0.553 across
        let across: Double = Double(middle) * step
        let expected: Double = 1.0 - 0.9 * (across - 0.1) / 0.9
        #expect(rounded([line.heights[middle]]) == rounded([expected]))
        #expect(rounded([line.heights[ResampledLine.count - 1]]) == [0.1])
    }
}
