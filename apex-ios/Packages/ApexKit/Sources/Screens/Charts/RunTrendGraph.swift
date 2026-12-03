import ScreenModels
import SwiftUI

/// A graph on Trends (run-decisions 7b, 8a): its plot (`RunTrendChart`) over a line at each of its scale's ticks, the
/// bottom one stronger, each tick's value at the right, and its months under it. A finger on the plot picks the week
/// under it, and lifting it lets go.
/// Design: design/export/app/run.dc.html, a Trends graph: the plot `right:32px`; a tick `border-top:1px solid`,
/// `#2C3039` at the foot and `rgba(237,238,240,0.06)` above; its value `right:0;width:26px;text-align:right`, 10/600
/// grey, its middle on the line (`top:calc(y - 7px)`); the months a row 14 high, 5 under the plot
/// (`height:14px;margin:5px 32px 0 0`), each centred on its week.
struct RunTrendGraph: View {
    let chart: RunChart
    /// The plot's height: the demo's per graph.
    let height: CGFloat
    /// Which week is `along` the plot (0 at its left, 1 at its right).
    let week: (_ along: Double) -> Int
    let pick: (Int) -> Void
    let release: () -> Void

    /// A finger on the plot. It is reset when the system cancels the drag (a scroll taking the touch over), and the
    /// pick is let go then too, not only when the finger lifts.
    @GestureState private var isTouching = false

    private enum Metric {
        static let plotToEdge: CGFloat = 32
        static let tickWidth: CGFloat = 1
        static let label: CGFloat = 26
        static let months: CGFloat = 14
        static let monthsTop: CGFloat = 5
    }

    var body: some View {
        VStack(spacing: Metric.monthsTop) {
            GeometryReader { proxy in
                let plot = proxy.size.width - Metric.plotToEdge
                ZStack(alignment: .topLeading) {
                    ticks(plot: plot, width: proxy.size.width)
                    RunTrendChart(chart: chart, look: .graph(height: height))
                        .frame(width: plot)
                        .contentShape(.rect)
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .updating($isTouching) { _, touching, _ in touching = true }
                                .onChanged { drag in
                                    let week = week(drag.location.x / max(plot, 1))
                                    if week != chart.picked { pick(week) }
                                }
                                .onEnded { _ in release() })
                }
            }
            .frame(height: height)
            .onChange(of: isTouching) { _, touching in
                if !touching { release() }
            }
            months
                .padding(.trailing, Metric.plotToEdge)
        }
    }

    /// A line across the plot at each tick, and its value at the right.
    private func ticks(plot: CGFloat, width: CGFloat) -> some View {
        ForEach(Array(chart.ticks.enumerated()), id: \.offset) { index, tick in
            let top = height * (1 - tick.level)
            Rectangle()
                .fill(index == 0 ? Tokens.Color.borderTop : Tokens.Color.tonalFill)
                .frame(width: plot, height: Metric.tickWidth)
                // CSS's `border-top` lies under `top`: the foot's just under the plot.
                .offset(y: top)
            Text(tick.text)
                .font(Tokens.Typography.graphLabel)
                .foregroundStyle(Tokens.Color.textMuted)
                .fixedSize()
                .frame(width: Metric.label, alignment: .trailing)
                .position(x: width - Metric.label / 2, y: top)
        }
    }

    private var months: some View {
        GeometryReader { proxy in
            ForEach(chart.months, id: \.along) { month in
                Text(month.text)
                    .font(Tokens.Typography.graphLabel)
                    .foregroundStyle(Tokens.Color.textMuted)
                    .fixedSize()
                    .position(x: proxy.size.width * month.along, y: Metric.months / 2)
            }
        }
        .frame(height: Metric.months)
    }
}
