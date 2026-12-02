import SwiftUI

/// A Progress tile's sparkline, 50 high: the line, a fill fading under it, and the dashed average (mock
/// `prog_training_6M.png`, Avg RPE), drawn by the renderer chosen.
struct SparkChart: View {
    let series: SparkSeries
    let renderer: ChartRenderer

    static let height: CGFloat = 50
    static let lineWidth: CGFloat = 1.5

    /// The fill under the line: the line's grey at a fifth, fading out by the foot.
    static var fill: LinearGradient {
        LinearGradient(colors: [Tokens.Color.textSoft.opacity(0.2), .clear], startPoint: .top, endPoint: .bottom)
    }

    var body: some View {
        Group {
            switch renderer {
            case .swiftCharts: SwiftSpark(series: series)
            case .drawn: DrawnSpark(series: series)
            }
        }
        .frame(height: Self.height)
    }
}
