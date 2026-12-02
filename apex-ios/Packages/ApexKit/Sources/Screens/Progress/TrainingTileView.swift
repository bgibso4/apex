import ScreenModels
import SwiftUI

/// One of Training's four tiles: its label, the range average, its chart over a hairline, and what this week has
/// so far (progress-decisions, Locked "Training tiles"; r2c for the number).
/// Design: design/export/app/progress.dc.html (`padding:12px 12px 10px`, the number `margin:4px 0 8px;gap:5px`, the
/// line under the chart `margin-top:6px`).
struct TrainingTileView: View {
    let tile: TrainingTile

    private enum Metric {
        static let top: CGFloat = 12
        static let bottom: CGFloat = 10
        static let sides: CGFloat = 12
        static let labelToValue: CGFloat = 4
        static let valueToUnit: CGFloat = 5
        static let valueToChart: CGFloat = 8
        static let chartToLine: CGFloat = 6
    }

    var body: some View {
        Card(padding: .card(top: Metric.top, bottom: Metric.bottom, sides: Metric.sides)) {
            VStack(alignment: .leading, spacing: 0) {
                Eyebrow(text: tile.title)
                HStack(alignment: .firstTextBaseline, spacing: Metric.valueToUnit) {
                    Text(tile.value)
                        .font(Tokens.Typography.tileDay)
                        // A number counts to its next value when the change is animated.
                        .contentTransition(.numericText())
                        .foregroundStyle(Tokens.Color.text)
                    Text(tile.unit)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textMuted)
                }
                .padding(.top, Metric.labelToValue)
                .padding(.bottom, Metric.valueToChart)
                chart
                Hairline()
                // A tile with no week to say keeps the line's room, so the four stay one height.
                Text(tile.line ?? " ")
                    .font(Tokens.Typography.body)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .lineLimit(1)
                    .padding(.top, Metric.chartToLine)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder private var chart: some View {
        switch tile.chart {
        case .bars(let bars): BarsChart(bars: bars)
        case .spark(let series): SparkChart(series: series)
        }
    }
}
