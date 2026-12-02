import Core
import ScreenModels
import Testing

/// A lift tile's line (plan 2026-12-02-progress, rule 21; progress-decisions turn 12).
struct TrendLineTests {
    private func line(_ values: [Double], everyDays step: Int = 7) -> TrendLine {
        let first = day("2026-06-01")
        let sessions = values.enumerated().map { (day: first.adding(days: $0.offset * step), value: $0.element) }
        return TrendLine(sessions, over: first...first.adding(days: max(values.count - 1, 1) * step))
    }

    /// Placed by day across the page and by value between the least and the most, 15% spare above and below.
    @Test func sessionsArePlacedByDayAndValue() {
        let points = line([300, 320, 310]).points

        #expect(points.map(\.along) == [0, 0.5, 1])
        #expect(points.map { ($0.level * 1000).rounded() / 1000 } == [0.15, 0.85, 0.5])
    }

    /// Under eight sessions the values are joined as they are; from eight, each is the median of itself and its
    /// neighbours, so one odd day does not spike the line. The ends stay.
    @Test func eightSessionsOrMoreAreSmoothedByAMedianOfThree() {
        let seven = line([300, 300, 400, 300, 300, 300, 300]).points.map(\.level)
        let eight = line([300, 300, 400, 300, 300, 300, 300, 310]).points.map(\.level)

        #expect(seven[2] == seven.max())
        #expect(Set(eight.dropLast()).count == 1)
        #expect(eight[7] > eight[6])
    }

    @Test func equalValuesSitAtMidHeightAndOneSessionInTheMiddle() {
        #expect(line([300, 300]).points.map(\.level) == [0.5, 0.5])
        #expect(
            TrendLine([(day: day("2026-06-01"), value: 300)], over: day("2026-06-01")...day("2026-06-01")).points
                == [TrendLine.Point(along: 0.5, level: 0.5)])
        #expect(line([]).points.isEmpty)
    }
}
