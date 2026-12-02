import Charts
import SwiftUI

/// The sparkline drawn by Swift Charts: an `AreaMark` with the fading fill under a `LineMark`, the average a dashed
/// `RuleMark`, on an axis of the values' positions.
struct SwiftSpark: View {
    let series: SparkSeries

    var body: some View {
        let domain = series.domain
        Chart {
            ForEach(Array(series.values.enumerated()), id: \.offset) { index, value in
                AreaMark(
                    x: .value("Index", index), yStart: .value("Foot", domain.lowerBound), yEnd: .value("Value", value)
                )
                .interpolationMethod(.linear)
                .foregroundStyle(SparkChart.fill)
                LineMark(x: .value("Index", index), y: .value("Value", value))
                    .interpolationMethod(.linear)
                    .foregroundStyle(Tokens.Color.textSoft)
                    .lineStyle(StrokeStyle(lineWidth: SparkChart.lineWidth, lineJoin: .round))
            }
            RuleMark(y: .value("Average", series.average))
                .foregroundStyle(Tokens.Color.textDim)
                .lineStyle(StrokeStyle(lineWidth: 1, dash: BarsChart.averageDash))
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartXScale(domain: 0...max(series.values.count - 1, 1))
        .chartYScale(domain: domain)
    }
}
