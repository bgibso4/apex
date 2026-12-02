import SwiftUI

/// A Progress training tile's mini bars, 40 high (mock `prog_training_6M.png`), drawn by the renderer chosen. A
/// change of range animates with whatever animation the change carries (Progress: `Tokens.Motion.chartRange`).
struct BarsChart: View {
    let bars: WeeklyBars
    let renderer: ChartRenderer

    /// The bar's share of its slot, and its corner: the Progress demo's.
    static let barShare: CGFloat = 0.7
    static let corner: CGFloat = 1.5
    static let height: CGFloat = 40
    /// The average's dash, the sparkline's too.
    static let averageDash: [CGFloat] = [3, 3]

    var body: some View {
        Group {
            switch renderer {
            case .swiftCharts: SwiftBars(bars: bars)
            case .drawn: DrawnBars(bars: bars)
            }
        }
        .frame(height: Self.height)
    }
}

extension WeeklyBars.Kind {
    /// A finished week grey, a deload darker; the week under way is only outlined, in the lighter grey.
    var fill: Color {
        switch self {
        case .normal: Tokens.Color.textMuted
        case .deload: Tokens.Color.barPlain
        case .thisWeek: Color.clear
        }
    }

    static let outline = Tokens.Color.textSecondary
}
