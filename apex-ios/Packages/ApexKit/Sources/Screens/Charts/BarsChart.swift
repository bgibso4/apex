import ScreenModels
import SwiftUI

/// A Training tile's bars, true to scale from zero: a bar per week or month, a deload darker, the one under way
/// outlined, a program's weeks ahead an empty track, and the dashed average (progress-decisions 21b, Locked
/// "Training charts"). One of the chart components of `Screens/Charts/`, the charts gateway: a chart is given a
/// value of ours, already scaled, and nothing outside this folder knows how it is drawn. Drawn in SwiftUI (Ben,
/// 2026-12-02: docs/decisions/2026-12-02-charts). It stands still: the 6M | 1Y morph and the bars growing in come
/// with the charts' motion (plan 2026-12-02-progress, 12c).
/// Design: design/export/app/progress.dc.html (`height:40px`; a bar `width:70%` of its slot, `border-radius:1.5px`).
struct BarsChart: View {
    let bars: WeeklyBars

    private enum Metric {
        static let barShare: CGFloat = 0.7
        static let corner: CGFloat = 1.5
        /// A week ahead: the demo's stub of a track, a tenth of the chart.
        static let ahead: CGFloat = 0.1
    }

    var body: some View {
        GeometryReader { proxy in
            let slot = proxy.size.width / CGFloat(max(bars.bars.count, 1))
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(Array(bars.bars.enumerated()), id: \.offset) { _, bar in
                    let shape = RoundedRectangle(cornerRadius: Metric.corner)
                    shape
                        .fill(fill(of: bar.kind))
                        .overlay {
                            if bar.kind == .underWay {
                                shape.strokeBorder(Tokens.Color.chartSeries, lineWidth: 1)
                            }
                        }
                        .frame(width: slot * Metric.barShare, height: proxy.size.height * height(of: bar))
                        .frame(width: slot)
                }
            }
            .frame(height: proxy.size.height, alignment: .bottom)
        }
        .averaged(at: bars.average)
        .frame(height: SparkChart.height)
    }

    private func height(of bar: WeeklyBars.Bar) -> CGFloat {
        bar.kind == .ahead ? Metric.ahead : bar.height
    }

    /// A training week in the darker series grey, a deload darker still (the demo's `#70727A` and `#3A3D45`); the
    /// week under way is only outlined, and a week ahead is the track.
    private func fill(of kind: WeeklyBars.Kind) -> Color {
        switch kind {
        case .training: Tokens.Color.chartSeriesDark
        case .deload: Tokens.Color.barPlain
        case .ahead: Tokens.Color.border
        case .underWay, .empty: .clear
        }
    }
}
