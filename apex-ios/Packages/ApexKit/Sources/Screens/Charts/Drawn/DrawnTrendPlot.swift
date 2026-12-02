import SwiftUI

/// The est. 1RM graph drawn with the app's own shapes: paths in a `GeometryReader`, a `DragGesture` for the press.
struct DrawnTrendPlot: View {
    let series: TrendSeries
    @Binding var pick: TrendSeries.Pick?

    var body: some View {
        GeometryReader { proxy in
            let map = Map(series: series, width: proxy.size.width - TrendStyle.labelColumn)
            let picked = pick.map { series.sessions[$0.index] }
            let block = picked.flatMap { series.block(containing: $0.date) }
            ZStack(alignment: .topLeading) {
                if let block {
                    let minX = map.x(max(block.start, series.start))
                    Rectangle()
                        .fill(Tokens.Color.tileLit)
                        .frame(width: map.x(min(block.end, series.end)) - minX, height: TrendStyle.plotHeight)
                        .offset(x: minX)
                }
                grid(map)
                Path { path in
                    for (index, session) in series.sessions.enumerated() {
                        let point = CGPoint(x: map.x(session.date), y: map.y(series.smoothed[index]))
                        if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                    }
                }
                .stroke(Tokens.Color.textSoft, style: StrokeStyle(lineWidth: TrendStyle.lineWidth, lineJoin: .round))
                Path { path in
                    for (index, step) in series.steps.enumerated() {
                        let point = CGPoint(x: map.x(step.date), y: map.y(step.value))
                        if index == 0 {
                            path.move(to: point)
                        } else {
                            path.addLine(to: CGPoint(x: point.x, y: path.currentPoint?.y ?? point.y))
                            path.addLine(to: point)
                        }
                    }
                }
                .stroke(Tokens.Color.textSecondary, lineWidth: TrendStyle.bestWidth)
                ForEach(series.records, id: \.self) { index in
                    Circle()
                        .fill(Tokens.Color.moss)
                        .frame(width: TrendStyle.dotDiameter, height: TrendStyle.dotDiameter)
                        .position(x: map.x(series.sessions[index].date), y: map.y(series.best[index]))
                }
                if let picked {
                    Rectangle()
                        .fill(Tokens.Color.text)
                        .frame(width: TrendStyle.ruleWidth, height: TrendStyle.plotHeight)
                        .offset(x: map.x(picked.date) - TrendStyle.ruleWidth / 2)
                }
                BlockStrip(blocks: series.blocks, range: series.start...series.end, picked: block?.id, position: map.x)
                    .offset(y: TrendStyle.plotHeight + TrendStyle.stripGap)
                ForEach(series.monthTicks, id: \.self) { month in
                    Text(month, format: .dateTime.month(.abbreviated))
                        .font(Tokens.Typography.graphLabel)
                        .foregroundStyle(Tokens.Color.textMuted)
                        .fixedSize()
                        .position(x: map.x(month), y: TrendStyle.height - TrendStyle.monthsHeight / 2)
                }
            }
            .contentShape(.rect)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        pick = series.pick(atX: drag.location.x, snapDistance: TrendStyle.snapDistance, position: map.x)
                    }
                    .onEnded { _ in pick = nil })
        }
    }

    /// The three faint lines, each labelled at the right edge.
    private func grid(_ map: Map) -> some View {
        ForEach(series.gridlines, id: \.self) { value in
            let level = map.y(value)
            Rectangle()
                .fill(Tokens.Color.border)
                .frame(width: map.width, height: TrendStyle.gridWidth)
                .offset(y: level - TrendStyle.gridWidth / 2)
            Text(value, format: .number.precision(.fractionLength(0)))
                .font(Tokens.Typography.graphLabel)
                .foregroundStyle(Tokens.Color.textMuted)
                .fixedSize()
                .position(x: map.width + TrendStyle.labelColumn / 2, y: level)
        }
    }

    /// Dates and pounds to points in the plot.
    private struct Map {
        let series: TrendSeries
        let width: CGFloat

        func x(_ date: Date) -> CGFloat {
            let span = series.end.timeIntervalSince(series.start)
            return width * date.timeIntervalSince(series.start) / span
        }

        func y(_ value: Double) -> CGFloat {
            let domain = series.domain
            return TrendStyle.plotHeight * (domain.upperBound - value) / (domain.upperBound - domain.lowerBound)
        }
    }
}
