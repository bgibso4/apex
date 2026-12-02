import SwiftUI

/// The sparkline drawn with the app's own shapes. The line is resampled to a fixed count of points, so a change of
/// range morphs the path instead of replacing it.
struct DrawnSpark: View {
    let series: SparkSeries

    var body: some View {
        let line = SampledLine.resampled(series.normalized)
        let domain = series.domain
        let average = (series.average - domain.lowerBound) / (domain.upperBound - domain.lowerBound)
        ZStack {
            Spark(line: line, closed: true).fill(SparkChart.fill)
            Spark(line: line, closed: false)
                .stroke(Tokens.Color.textSoft, style: StrokeStyle(lineWidth: SparkChart.lineWidth, lineJoin: .round))
            AverageLine(level: average)
                .stroke(Tokens.Color.textDim, style: StrokeStyle(lineWidth: 1, dash: BarsChart.averageDash))
        }
    }

    /// The line, or the area under it down to the foot.
    private nonisolated struct Spark: Shape {
        var line: SampledLine
        let closed: Bool

        var animatableData: SampledLine {
            get { line }
            set { line = newValue }
        }

        func path(in rect: CGRect) -> Path {
            Path { path in
                let step = rect.width / CGFloat(max(line.values.count - 1, 1))
                for (index, value) in line.values.enumerated() {
                    let point = CGPoint(x: CGFloat(index) * step, y: rect.height * (1 - value))
                    if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                if closed {
                    path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
                    path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
                    path.closeSubpath()
                }
            }
        }
    }
}
