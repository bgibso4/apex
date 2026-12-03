import ScreenModels
import SwiftUI

/// The Program summary's Recovery card (summary-decisions, "Recovery chart" and "Recovery reference", 10a locked):
/// the run's averages, the legend, the 0–50–100 scale with Strain at its right, then a row per block, its name above
/// its recovery bar (light) and sleep bar (dark), its strain at the row's end. No green: the bars are greys, always
/// (turn 9). Drawn by hand: the charts technology is Ben's (issue 221). The bars grow from the 0 line as the card
/// arrives, over 500 ms, as the demo does (Ben, 2026-12-03: decisions page, card 21, "Grow").
/// Design: design/export/app/summary.dc.html, the Recovery card; each measurement below cites its CSS.
struct SummaryRecoveryCard: View {
    let recovery: RunRecovery

    private enum Metric {
        /// The averages' grid: `gap:4px;margin-bottom:14px;padding-bottom:12px`, a label `margin-top:2px`.
        static let averagesGap: CGFloat = 4
        static let averagesBelow: CGFloat = 12
        static let averagesToLegend: CGFloat = 14
        static let averageLabelTop: CGFloat = 2
        /// The legend: `gap:16px;margin-bottom:12px`, a swatch `width:10px;height:4px;border-radius:2px`, `gap:6px`.
        static let legendGap: CGFloat = 16
        static let legendBelow: CGFloat = 12
        static let swatch = CGSize(width: 10, height: 4)
        static let swatchGap: CGFloat = 6
        /// The scale's row: `height:12px;margin-bottom:4px`; the strain column `width:34px`, `gap:10px` before it.
        static let scaleHeight: CGFloat = 12
        static let scaleBelow: CGFloat = 4
        static let strainWidth: CGFloat = 34
        static let columnGap: CGFloat = 10
        /// A block's row: `padding:2px 0 0` for the first, `10px` for the rest; its name `margin-bottom:4px`; its
        /// bars `height:8px`, `gap:3px`, `border-radius:0 3px 3px 0`; the chart's foot `padding-bottom:2px`.
        static let firstRowTop: CGFloat = 2
        static let rowTop: CGFloat = 10
        static let nameBelow: CGFloat = 4
        static let barHeight: CGFloat = 8
        static let barGap: CGFloat = 3
        static let barRadius: CGFloat = 3
        static let chartFoot: CGFloat = 2
        /// The reference lines: `border-left:1px`, solid at 0, dashed at 50 and 100.
        static let line: CGFloat = 1
        static let dash: [CGFloat] = [3, 3]
    }

    var body: some View {
        Card {
            VStack(spacing: 0) {
                averages
                    .padding(.bottom, Metric.averagesBelow)
                Hairline()
                    .padding(.bottom, Metric.averagesToLegend)
                legend
                    .padding(.bottom, Metric.legendBelow)
                scale
                    .padding(.bottom, Metric.scaleBelow)
                rows
                    .padding(.bottom, Metric.chartFoot)
                    .background(alignment: .leading) { lines.padding(.trailing, Metric.strainWidth + Metric.columnGap) }
            }
        }
    }

    /// "71%" Recovery · avg, "82%" Sleep · avg, "11.4" Strain · avg: three equal columns, centred.
    private var averages: some View {
        HStack(alignment: .top, spacing: Metric.averagesGap) {
            average(recovery.recovery, label: "Recovery · avg")
            average(recovery.sleep, label: "Sleep · avg")
            average(recovery.strain, label: "Strain · avg")
        }
    }

    private func average(_ value: String, label: String) -> some View {
        VStack(spacing: Metric.averageLabelTop) {
            Text(value)
                .font(Tokens.Typography.readout)
                .tracking(Tokens.Typography.readoutTracking)
                .foregroundStyle(Tokens.Color.text)
            Eyebrow(text: label)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private var legend: some View {
        HStack(spacing: Metric.legendGap) {
            swatch("Recovery", Tokens.Color.chartSeries)
            swatch("Sleep", Tokens.Color.chartSeriesDark)
        }
        .frame(maxWidth: .infinity)
    }

    private func swatch(_ name: String, _ color: Color) -> some View {
        HStack(spacing: Metric.swatchGap) {
            Capsule().fill(color).frame(width: Metric.swatch.width, height: Metric.swatch.height)
            Text(name)
                .font(Tokens.Typography.metricLabel)
                .foregroundStyle(Tokens.Color.textSecondary)
        }
    }

    /// 0, 50 and 100 over the bars' width, set in from the left by the row's gap: the demo's row opens with an empty
    /// `width:0px` span and its `gap:10px`, so 0 stands 10 right of its line and 50 5 right of its own, while 100 ends
    /// on its line. Strain over its column.
    private var scale: some View {
        HStack(spacing: Metric.columnGap) {
            ZStack {
                Text("0").frame(maxWidth: .infinity, alignment: .leading)
                Text("50")
                Text("100").frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(Tokens.Typography.metricLabel)
            .foregroundStyle(Tokens.Color.textMuted)
            .frame(height: Metric.scaleHeight)
            .padding(.leading, Metric.columnGap)
            // `width:34px;text-align:right`: the word is wider than its column and runs on past it to the right, as
            // the demo draws it, clear of the scale's 100.
            Eyebrow(text: "Strain")
                .fixedSize()
                .frame(width: Metric.strainWidth, alignment: .leading)
        }
    }

    private var rows: some View {
        Arrives { hasArrived in
            rows(grown: hasArrived)
        }
    }

    private func rows(grown: Bool) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(recovery.blocks.enumerated()), id: \.element.id) { index, block in
                VStack(alignment: .leading, spacing: Metric.nameBelow) {
                    Text(block.name)
                        .font(Tokens.Typography.metricLabel)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .lineLimit(1)
                        .padding(.trailing, Metric.strainWidth + Metric.columnGap)
                    HStack(spacing: Metric.columnGap) {
                        VStack(spacing: Metric.barGap) {
                            bar(block.recovery, Tokens.Color.chartSeries, grown: grown)
                            bar(block.sleep, Tokens.Color.chartSeriesDark, grown: grown)
                        }
                        Text(block.strain ?? "")
                            .font(Tokens.Typography.helper)
                            .foregroundStyle(Tokens.Color.text)
                            .frame(width: Metric.strainWidth, alignment: .trailing)
                    }
                }
                .padding(.top, index == 0 ? Metric.firstRowTop : Metric.rowTop)
            }
        }
    }

    /// A bar from the 0 line, as long as its percent's share of 100: true to scale. None for no number. Until
    /// `grown` it is drawn at no length, and grows to it from the 0 line.
    private func bar(_ percent: Int?, _ color: Color, grown: Bool) -> some View {
        GeometryReader { proxy in
            UnevenRoundedRectangle(bottomTrailingRadius: Metric.barRadius, topTrailingRadius: Metric.barRadius)
                .fill(color)
                .frame(width: proxy.size.width * Double(percent ?? 0) / 100)
                .animation(Tokens.Motion.chartBars) { $0.scaleEffect(x: grown ? 1 : 0, anchor: .leading) }
        }
        .frame(height: Metric.barHeight)
    }

    /// The faint lines at 0 (solid), 50 and 100 (dashed), as tall as the rows.
    private var lines: some View {
        GeometryReader { proxy in
            Path { path in
                path.move(to: CGPoint(x: Metric.line / 2, y: 0))
                path.addLine(to: CGPoint(x: Metric.line / 2, y: proxy.size.height))
            }
            .stroke(Tokens.Color.borderTop, lineWidth: Metric.line)
            Path { path in
                for across in [proxy.size.width / 2, proxy.size.width - Metric.line / 2] {
                    path.move(to: CGPoint(x: across, y: 0))
                    path.addLine(to: CGPoint(x: across, y: proxy.size.height))
                }
            }
            .stroke(Tokens.Color.border, style: StrokeStyle(lineWidth: Metric.line, dash: Metric.dash))
        }
    }
}
