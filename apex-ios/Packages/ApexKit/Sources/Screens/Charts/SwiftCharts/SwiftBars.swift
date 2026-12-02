import Charts
import SwiftUI

/// The training tile's bars drawn by Swift Charts: a `BarMark` per bar on a category axis, the average a dashed
/// `RuleMark`. Swift Charts has no stroke for a bar, so the week under way's outline is drawn over the plot from
/// `ChartProxy`.
struct SwiftBars: View {
    let bars: WeeklyBars

    var body: some View {
        Chart {
            ForEach(bars.bars) { bar in
                BarMark(
                    x: .value("Bar", String(bar.id)),
                    y: .value("Value", bar.value),
                    width: .ratio(BarsChart.barShare)
                )
                .cornerRadius(BarsChart.corner)
                .foregroundStyle(bar.kind.fill)
            }
            RuleMark(y: .value("Average", bars.average))
                .foregroundStyle(Tokens.Color.textDim)
                .lineStyle(StrokeStyle(lineWidth: 1, dash: BarsChart.averageDash))
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: 0...bars.peak)
        .chartOverlay { chart in
            GeometryReader { proxy in
                if let frame = chart.plotFrame, let bar = bars.bars.last(where: { $0.kind == .thisWeek }),
                    let center = chart.position(forX: String(bar.id)), let top = chart.position(forY: bar.value)
                {
                    let plot = proxy[frame]
                    let width = plot.width / CGFloat(bars.bars.count) * BarsChart.barShare
                    RoundedRectangle(cornerRadius: BarsChart.corner)
                        .strokeBorder(WeeklyBars.Kind.outline, lineWidth: 1)
                        .frame(width: width, height: plot.height - top)
                        .offset(x: plot.minX + center - width / 2, y: plot.minY + top)
                }
            }
        }
    }
}
