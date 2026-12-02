import ScreenModels
import SwiftUI

/// A lift tile's est. 1RM line, edge to edge at the tile's foot, with the fill fading under it (progress-decisions
/// 11c). Drawn in SwiftUI, standing still (`BarsChart` says why). Exercise detail's graph, with its drag and dots,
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
            Line(line: line, closed: true)
                .fill(
                    LinearGradient(
                        colors: [Tokens.Color.chartSeries.opacity(Metric.fill), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            Line(line: line, closed: false)
                .stroke(Tokens.Color.chartSeries, style: StrokeStyle(lineWidth: Metric.lineWidth, lineJoin: .round))
        }
        .frame(height: Metric.height)
    }

    /// The line, or the area under it down to the foot. One session alone is a level line across the tile.
    private nonisolated struct Line: Shape {
        let line: TrendLine
        let closed: Bool

        func path(in rect: CGRect) -> Path {
            var points = line.points.map {
                CGPoint(x: rect.width * $0.along, y: rect.height * (1 - $0.level))
            }
            if let only = points.first, points.count == 1 {
                points = [CGPoint(x: rect.minX, y: only.y), CGPoint(x: rect.maxX, y: only.y)]
            }
            return Path { path in
                guard let first = points.first, let last = points.last else { return }
                path.move(to: first)
                path.addLines(Array(points.dropFirst()))
                if closed {
                    path.addLine(to: CGPoint(x: last.x, y: rect.maxY))
                    path.addLine(to: CGPoint(x: first.x, y: rect.maxY))
                    path.closeSubpath()
                }
            }
        }
    }
}
