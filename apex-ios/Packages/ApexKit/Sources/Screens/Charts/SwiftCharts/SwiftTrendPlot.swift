import Charts
import SwiftUI

/// The est. 1RM graph drawn by Swift Charts. The marks are the chart's; the block strip is the app's own
/// `BlockStrip`, laid under the plot from `ChartProxy`, and the press is a `DragGesture` in `chartOverlay`, because
/// `chartXSelection` gives a raw date with no way to snap it to a PR.
struct SwiftTrendPlot: View {
    let series: TrendSeries
    @Binding var pick: TrendSeries.Pick?

    var body: some View {
        let picked = pick.map { series.sessions[$0.index] }
        let block = picked.flatMap { series.block(containing: $0.date) }
        let domain = series.domain
        Chart {
            if let block {
                RectangleMark(
                    xStart: .value("Start", max(block.start, series.start)),
                    xEnd: .value("End", min(block.end, series.end)),
                    yStart: .value("Foot", domain.lowerBound),
                    yEnd: .value("Top", domain.upperBound)
                )
                .foregroundStyle(Tokens.Color.tileLit)
            }
            ForEach(series.sessions) { session in
                LineMark(
                    x: .value("Date", session.date),
                    y: .value("Est. 1RM", series.smoothed[session.id]),
                    series: .value("Line", "Est. 1RM")
                )
                .foregroundStyle(Tokens.Color.textSoft)
                .lineStyle(StrokeStyle(lineWidth: TrendStyle.lineWidth, lineJoin: .round))
            }
            ForEach(series.steps) { step in
                LineMark(x: .value("Date", step.date), y: .value("Best", step.value), series: .value("Line", "Best"))
                    .interpolationMethod(.stepEnd)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .lineStyle(StrokeStyle(lineWidth: TrendStyle.bestWidth))
            }
            ForEach(series.records, id: \.self) { index in
                PointMark(x: .value("Date", series.sessions[index].date), y: .value("PR", series.best[index]))
                    .foregroundStyle(Tokens.Color.moss)
                    .symbolSize(TrendStyle.dotDiameter * TrendStyle.dotDiameter)
            }
            if let picked {
                RuleMark(x: .value("Date", picked.date))
                    .foregroundStyle(Tokens.Color.text)
                    .lineStyle(StrokeStyle(lineWidth: TrendStyle.ruleWidth))
            }
        }
        .chartXScale(domain: series.start...series.end)
        .chartYScale(domain: domain)
        .chartYAxis {
            AxisMarks(position: .trailing, values: series.gridlines) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: TrendStyle.gridWidth))
                    .foregroundStyle(Tokens.Color.border)
                AxisValueLabel()
                    .font(Tokens.Typography.graphLabel)
                    .foregroundStyle(Tokens.Color.textMuted)
            }
        }
        .chartXAxis {
            AxisMarks(values: series.monthTicks) { _ in
                AxisValueLabel(
                    format: .dateTime.month(.abbreviated), anchor: .top, verticalSpacing: TrendStyle.monthsDrop
                )
                .font(Tokens.Typography.graphLabel)
                .foregroundStyle(Tokens.Color.textMuted)
            }
        }
        .chartOverlay { chart in
            GeometryReader { proxy in
                if let frame = chart.plotFrame {
                    let plot = proxy[frame]
                    let position = { (date: Date) in plot.minX + (chart.position(forX: date) ?? 0) }
                    BlockStrip(
                        blocks: series.blocks, range: series.start...series.end, picked: block?.id, position: position
                    )
                    .offset(y: plot.maxY + TrendStyle.stripGap)
                    Rectangle()
                        .fill(Color.clear)
                        .contentShape(.rect)
                        .frame(width: plot.width, height: plot.height)
                        .offset(x: plot.minX, y: plot.minY)
                        .gesture(
                            DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
                                .onChanged { drag in
                                    pick = series.pick(
                                        atX: drag.location.x, snapDistance: TrendStyle.snapDistance, position: position)
                                }
                                .onEnded { _ in pick = nil })
                }
            }
            .coordinateSpace(.named(Self.space))
        }
    }

    private static let space = "trendPlot"
}
