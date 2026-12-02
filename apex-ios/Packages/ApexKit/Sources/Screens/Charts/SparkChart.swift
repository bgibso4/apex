import ScreenModels
import SwiftUI

/// A Training tile's line, Avg RPE: a point per week or month that has a rating, each over its slot's middle, and
/// the dashed average (progress-decisions 20b). Drawn in SwiftUI; a change of range morphs the line (`PlottedLine`).
/// Design: design/export/app/progress.dc.html (`height:40px`, `stroke-width="1.8"`).
struct SparkChart: View {
    let series: SparkSeries

    /// A Training tile's chart, bars or line: `height:40px`.
    static let height: CGFloat = 40
    private static let lineWidth: CGFloat = 1.8

    var body: some View {
        PlottedLine(points)
            .stroke(Tokens.Color.chartSeries, style: StrokeStyle(lineWidth: Self.lineWidth, lineJoin: .round))
            .averaged(at: series.average)
            .frame(height: Self.height)
    }

    /// Each point over its slot's middle. One rated week alone is a short level stroke across its slot: a point
    /// has no line.
    private var points: [(across: Double, height: Double)] {
        let slot = 1 / Double(max(series.slots, 1))
        let points = series.points.map { (across: (Double($0.slot) + 0.5) * slot, height: $0.level) }
        guard let only = points.first, points.count == 1 else { return points }
        return [(only.across - slot / 2, only.height), (only.across + slot / 2, only.height)]
    }
}
