import ScreenModels
import SwiftUI

/// A Training tile's bars, true to scale from zero: a bar per week or month, a deload darker, the one under way
/// outlined, a program's weeks ahead an empty track, and the dashed average (progress-decisions 21b, Locked
/// "Training charts"). One of the chart components of `Screens/Charts/`, the charts gateway: a chart is given a
/// value of ours, already scaled, and nothing outside this folder knows how it is drawn. Drawn in SwiftUI (Ben,
/// 2026-12-02: docs/decisions/2026-12-02-charts). A change of range moves and resizes every bar, with whatever
/// animation the change carries (Progress: `Tokens.Motion.chartRange`).
/// Design: design/export/app/progress.dc.html (`height:40px`; a bar `width:70%` of its slot, `border-radius:1.5px`).
struct BarsChart: View {
    let bars: WeeklyBars

    private enum Metric {
        static let barShare: CGFloat = 0.7
        static let corner: CGFloat = 1.5
        /// A week ahead: the demo's stub of a track, a tenth of the chart.
        static let ahead: CGFloat = 0.1
        /// Room for more bars than a page draws by week (6M is 26 weeks and the one under way; 1Y and All go by
        /// month), so a program's run longer than 6M still fits.
        static let slots = 54
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let slot = size.width / CGFloat(max(bars.bars.count, 1))
            let width = slot * Metric.barShare
            Arrives { hasArrived in
                ZStack(alignment: .bottomLeading) {
                    // Every slot is drawn whether it holds a bar or not, so a bar keeps its identity across a
                    // change of range: one with fewer bars folds the spare slots into the right edge.
                    ForEach(0..<max(Metric.slots, bars.bars.count), id: \.self) { index in
                        let bar = index < bars.bars.count ? bars.bars[index] : nil
                        let shape = RoundedRectangle(cornerRadius: Metric.corner)
                        shape
                            .fill(bar.map { fill(of: $0.kind) } ?? .clear)
                            .overlay {
                                shape
                                    .strokeBorder(Tokens.Color.chartSeries, lineWidth: 1)
                                    .opacity(bar?.kind == .underWay ? 1 : 0)
                            }
                            .frame(width: bar == nil ? 0 : width, height: size.height * (bar.map(height) ?? 0))
                            // A bar leaving is gone early in the morph, so the spare slots folding into the right
                            // edge are not a crowd of shrinking bars mid-way; one arriving grows with the rest.
                            .transaction { change in
                                if bar == nil, change.animation != nil { change.animation = Tokens.Motion.quick }
                            } body: { view in
                                view.opacity(bar == nil ? 0 : 1)
                            }
                            // The bars grow once, on arrival, in 500 ms as every bar in the app grows (Ben,
                            // 2026-12-03: decisions page, card 25, over motion 23a's 600).
                            .animation(Tokens.Motion.chartBars) { growing in
                                growing.scaleEffect(y: hasArrived ? 1 : 0, anchor: .bottom)
                            }
                            .offset(x: bar == nil ? size.width : slot * CGFloat(index) + (slot - width) / 2)
                    }
                }
                .frame(width: size.width, height: size.height, alignment: .bottomLeading)
            }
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
