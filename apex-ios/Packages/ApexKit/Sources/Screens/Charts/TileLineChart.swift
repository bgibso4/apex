import ScreenModels
import SwiftUI

/// A lift tile's est. 1RM line, edge to edge at the tile's foot, with the fill fading under it (progress-decisions
/// 11c). Drawn in SwiftUI; a change of range morphs the line (`PlottedLine`). Exercise detail's graph, with its drag and dots,
/// is another component (segment 13).
/// Design: design/export/app/progress.dc.html (`height="50"`, `stroke-width="1.6"`, the fill `#A4A5AC` from 28% to
/// clear).
struct TileLineChart: View {
    let line: TrendLine

    private enum Metric {
        static let height: CGFloat = 50
        static let lineWidth: CGFloat = 1.6
        static let fill = 0.28
    }

    var body: some View {
        ZStack {
            PlottedLine(points, isArea: true)
                .fill(
                    LinearGradient(
                        colors: [Tokens.Color.chartSeries.opacity(Metric.fill), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            PlottedLine(points)
                .stroke(Tokens.Color.chartSeries, style: StrokeStyle(lineWidth: Metric.lineWidth, lineJoin: .round))
        }
        .frame(height: Metric.height)
    }

    /// One session alone is a level line across the tile.
    private var points: [(across: Double, height: Double)] {
        let points = line.points.map { (across: $0.along, height: $0.level) }
        guard let only = points.first, points.count == 1 else { return points }
        return [(0, only.height), (1, only.height)]
    }
}
