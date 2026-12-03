import ScreenModels
import SwiftUI

/// A Run trend's graph: a mark a week (a bar, or a dot for pace) under the white 4-week average line, or for Pain
/// its two lines, After dotted (run-decisions 26a, 28b). Drawn in SwiftUI, as every chart of `Screens/Charts/`.
/// Design: design/export/app/run.dc.html, the tab's tiles (`height:40px`; a bar `width:70%` of its week,
/// `border-radius:1.5px`, `#3A3D45`; a dot 4 pt, `#55575F`; the line `stroke-width="1.8"`, After `#A4A5AC` with
/// `stroke-dasharray="0.1 3.5"`).
struct RunTrendChart: View {
    let chart: RunChart

    private enum Metric {
        static let barShare: CGFloat = 0.7
        static let corner: CGFloat = 1.5
        static let dot: CGFloat = 4
        static let lineWidth: CGFloat = 1.8
        static let dash: [CGFloat] = [0.1, 3.5]
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let slot = size.width / CGFloat(max(chart.levels.count, chart.lines.first?.count ?? 0, 1))
            ZStack(alignment: .bottomLeading) {
                ForEach(Array(chart.levels.enumerated()), id: \.offset) { index, level in
                    if let level { mark(level, at: index, slot: slot, in: size) }
                }
                ForEach(Array(chart.lines.enumerated()), id: \.offset) { index, line in
                    PlottedLine(points(line))
                        .stroke(
                            index == 0 ? Tokens.Color.text : Tokens.Color.chartSeries,
                            style: index == 0
                                ? StrokeStyle(lineWidth: Metric.lineWidth, lineCap: .round, lineJoin: .round)
                                : StrokeStyle(
                                    lineWidth: Metric.lineWidth, lineCap: .round, lineJoin: .round, dash: Metric.dash)
                        )
                }
            }
            .frame(width: size.width, height: size.height, alignment: .bottomLeading)
        }
        .frame(height: SparkChart.height)
    }

    @ViewBuilder private func mark(_ level: Double, at index: Int, slot: CGFloat, in size: CGSize) -> some View {
        let centre = slot * (CGFloat(index) + 0.5)
        switch chart.marks {
        case .bars:
            RoundedRectangle(cornerRadius: Metric.corner)
                .fill(Tokens.Color.ringPlanned)
                .frame(width: slot * Metric.barShare, height: size.height * level)
                .offset(x: centre - slot * Metric.barShare / 2)
        case .dots:
            Circle()
                .fill(Tokens.Color.chartDot)
                .frame(width: Metric.dot, height: Metric.dot)
                .offset(x: centre - Metric.dot / 2, y: -(size.height * level - Metric.dot / 2))
        case .none:
            EmptyView()
        }
    }

    /// A level a week, each over its week's middle.
    private func points(_ line: [Double]) -> [(across: Double, height: Double)] {
        let slot = 1 / Double(max(line.count, 1))
        return line.enumerated().map { index, level in ((Double(index) + 0.5) * slot, level) }
    }
}

/// Pain's key under its graph: During, a short solid line, and After, a dotted one (28b).
/// Design: the tile's foot (`width:10px`, `border-top:2px`, `margin-right:4px`).
struct PainLegend: View {
    private enum Metric {
        static let swatch: CGFloat = 10
        static let swatchWidth: CGFloat = 2
        static let swatchToWord: CGFloat = 4
        /// After's `border-top:2px dotted`: a 2 pt dot, a 2 pt gap.
        static let dots: [CGFloat] = [2, 2]
        /// "During &nbsp; ": two spaces of the 11 pt line.
        static let between: CGFloat = 6
    }

    var body: some View {
        HStack(spacing: Metric.between) {
            item("During", dotted: false)
            item("After", dotted: true)
        }
    }

    private func item(_ word: String, dotted: Bool) -> some View {
        HStack(spacing: Metric.swatchToWord) {
            Path { path in
                path.move(to: .zero)
                path.addLine(to: CGPoint(x: Metric.swatch, y: 0))
            }
            .stroke(
                dotted ? Tokens.Color.chartSeries : Tokens.Color.text,
                style: StrokeStyle(lineWidth: Metric.swatchWidth, dash: dotted ? Metric.dots : [])
            )
            .frame(width: Metric.swatch, height: Metric.swatchWidth)
            Text(word)
        }
    }
}
