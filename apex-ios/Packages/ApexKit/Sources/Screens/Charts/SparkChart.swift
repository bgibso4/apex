import ScreenModels
import SwiftUI

/// A Training tile's line, Avg RPE: a point per week or month that has a rating, each over its slot's middle, and
/// the dashed average (progress-decisions 20b). Drawn in SwiftUI, standing still (`BarsChart` says why).
/// Design: design/export/app/progress.dc.html (`height:40px`, `stroke-width="1.8"`).
struct SparkChart: View {
    let series: SparkSeries

    /// A Training tile's chart, bars or line: `height:40px`.
    static let height: CGFloat = 40
    private static let lineWidth: CGFloat = 1.8

    var body: some View {
        Line(series: series)
            .stroke(Tokens.Color.chartSeries, style: StrokeStyle(lineWidth: Self.lineWidth, lineJoin: .round))
            .averaged(at: series.average)
            .frame(height: Self.height)
    }

    private nonisolated struct Line: Shape {
        let series: SparkSeries

        func path(in rect: CGRect) -> Path {
            let slot = rect.width / CGFloat(max(series.slots, 1))
            let points = series.points.map {
                CGPoint(x: (CGFloat($0.slot) + 0.5) * slot, y: rect.height * (1 - $0.level))
            }
            return Path { path in
                guard let first = points.first else { return }
                // One rated week alone is a short level stroke across its slot: a point has no line.
                path.move(to: points.count == 1 ? CGPoint(x: first.x - slot / 2, y: first.y) : first)
                path.addLines(
                    points.count == 1 ? [CGPoint(x: first.x + slot / 2, y: first.y)] : Array(points.dropFirst()))
            }
        }
    }
}
