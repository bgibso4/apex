import ScreenModels
import SwiftUI

/// One of Trends' graphs in its card (run-decisions 7b, 27c): its title at the left, its number with its unit at
/// the right, on three of them a key, then the graph.
/// Design: design/export/app/run.dc.html, a Trends card (`padding:12px 14px 10px`); the head `gap:8px`, the number
/// 15/700, its unit 12/500 grey; the key `gap:12px;margin-top:6px`, 11/500 grey, a swatch `margin-right:5px` (the
/// line 14 × 2 white, a bar 7 × 9 `border-radius:1.5px` `#3A3D45`, a dot 5 `#55575F`); the graph `margin-top:12px`.
struct RunGraphCard: View {
    let graph: RunGraph
    /// The plot's height: the demo's for this graph.
    let height: CGFloat
    let week: (_ along: Double) -> Int
    let pick: (Int) -> Void
    let release: () -> Void

    private enum Metric {
        static let padding = EdgeInsets.card(top: 12, bottom: 10, sides: 14)
        static let head: CGFloat = 8
        static let keyTop: CGFloat = 6
        static let keyGap: CGFloat = 12
        static let swatchToWord: CGFloat = 5
        static let line = CGSize(width: 14, height: 2)
        static let bar = CGSize(width: 7, height: 9)
        static let barCorner: CGFloat = 1.5
        static let dot: CGFloat = 5
        static let graphTop: CGFloat = 12
    }

    var body: some View {
        Card(padding: Metric.padding) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: Metric.head) {
                    Eyebrow(text: graph.title)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(graph.value)
                        .font(Tokens.Typography.recordValue)
                        .foregroundStyle(Tokens.Color.text)
                        // A chip or an arrow counts it to the new range's (motion u1).
                        .contentTransition(.numericText())
                    if let unit = graph.unit {
                        Text(unit)
                            .font(Tokens.Typography.helper)
                            .foregroundStyle(Tokens.Color.textMuted)
                    }
                }
                if let legend = graph.legend {
                    HStack(spacing: Metric.keyGap) {
                        key("4-week average") {
                            Rectangle()
                                .fill(Tokens.Color.text)
                                .frame(width: Metric.line.width, height: Metric.line.height)
                        }
                        key(legend) { swatch }
                    }
                    .padding(.top, Metric.keyTop)
                }
                RunTrendGraph(chart: graph.chart, height: height, week: week, pick: pick, release: release)
                    .padding(.top, Metric.graphTop)
            }
        }
    }

    /// A bar or a dot, as the graph marks its weeks.
    @ViewBuilder private var swatch: some View {
        switch graph.chart.marks {
        case .bars:
            RoundedRectangle(cornerRadius: Metric.barCorner)
                .fill(Tokens.Color.ringPlanned)
                .frame(width: Metric.bar.width, height: Metric.bar.height)
        case .dots:
            Circle()
                .fill(Tokens.Color.chartDot)
                .frame(width: Metric.dot, height: Metric.dot)
        case .none:
            EmptyView()
        }
    }

    private func key(_ word: String, @ViewBuilder swatch: () -> some View) -> some View {
        HStack(spacing: Metric.swatchToWord) {
            swatch()
            Text(word)
                .font(Tokens.Typography.body)
                .foregroundStyle(Tokens.Color.textSecondary)
        }
    }
}
