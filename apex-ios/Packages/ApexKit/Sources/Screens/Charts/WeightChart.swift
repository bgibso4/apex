import ScreenModels
import SwiftUI

/// Exercise detail's Weight graph for an accessory, drawn: three faint unlabelled lines at round weights, a grey bar of
/// average reps per set for each session (or month, quarter, half-year), the weight as a step line over them, the
/// program strip, the months, and the legend. Pressing and dragging picks the nearest bar, with no snap and no tap:
/// it turns white, a rule and dot mark it on the weight line, its block lights; the pick is the caller's, whose
/// readout shows it (APEX README, "Accessory graph"). The est. 1RM graph's plot, strip, months and legend
/// (`TrendStyle`). Design: design/export/app/accessory.dc.html, the Weight card's svg and legend.
struct WeightChart: View {
    let series: WeightSeries
    @Binding var pick: Int?

    private enum Metric {
        /// The high line `y="12.0"`; the low `y="92.0"`, 14 above the tallest bar.
        static let top: CGFloat = 12
        static let aboveBars: CGFloat = 14
        /// The bars from the lowest average reps to the highest: `height` 6 to 44.
        static let shortestBar: CGFloat = 6
        static let tallestBar: CGFloat = 44
        /// A session's bar `width="7"`; a bucket's its months less 2 at each side, at least `width="3"`.
        static let sessionBar: CGFloat = 7
        static let bucketInset: CGFloat = 2
        static let narrowestBar: CGFloat = 3
        static let barRadius: CGFloat = 1.5
        /// The legend's reps swatch: `width:6px;height:10px;border-radius:1.5px`.
        static let repsSwatch = CGSize(width: 6, height: 10)

        /// The low line's place: the weight takes the plot down to just above the tallest bar.
        static var bottom: CGFloat { TrendStyle.plotHeight - tallestBar - aboveBars }
    }

    var body: some View {
        VStack(spacing: TrendStyle.legendTop) {
            GeometryReader { proxy in
                plot(width: proxy.size.width - TrendStyle.labelColumn)
            }
            .frame(height: TrendStyle.height)
            legend
        }
    }

    private func plot(width: CGFloat) -> some View {
        // A pick held over a page with fewer bars draws nothing.
        let picked = pick.flatMap { series.bars.indices.contains($0) ? $0 : nil }
        let segment = picked.flatMap(series.segment)
        return ZStack(alignment: .topLeading) {
            if let segment {
                let picked = series.strip.segments[segment]
                Rectangle()
                    .fill(Tokens.Color.graphColumn)
                    .frame(width: width * (picked.end - picked.start), height: TrendStyle.plotHeight)
                    .offset(x: width * picked.start)
            }
            ForEach(series.scale.map(y) + [TrendStyle.plotHeight], id: \.self) { level in
                Rectangle()
                    .fill(Tokens.Color.border)
                    .frame(width: width, height: TrendStyle.gridWidth)
                    .offset(y: level - TrendStyle.gridWidth / 2)
            }
            bars(width: width, picked: picked)
            line(width: width)
            if let picked {
                mark(series.bars[picked], width: width)
            }
            BlockStrip(strip: series.strip, picked: segment, width: width)
                .offset(y: TrendStyle.stripTop)
            ChartMonths(months: series.months, width: width)
        }
        .frame(width: width + TrendStyle.labelColumn, height: TrendStyle.height, alignment: .topLeading)
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { drag in pick = series.pick(at: drag.location.x, width: width) }
                .onEnded { _ in pick = nil })
    }

    private func bars(width: CGFloat, picked: Int?) -> some View {
        ForEach(series.bars.indices, id: \.self) { index in
            let bar = series.bars[index]
            let height = Metric.shortestBar + bar.reps * (Metric.tallestBar - Metric.shortestBar)
            let barWidth =
                bar.isSession
                ? Metric.sessionBar
                : max(width * (bar.end - bar.start) - 2 * Metric.bucketInset, Metric.narrowestBar)
            RoundedRectangle(cornerRadius: Metric.barRadius)
                .fill(index == picked ? Tokens.Color.text : Tokens.Color.chartSeriesDark)
                .frame(width: barWidth, height: height)
                .offset(x: width * bar.centre - barWidth / 2, y: TrendStyle.plotHeight - height)
        }
    }

    /// The weight, held level until it changes.
    private func line(width: CGFloat) -> some View {
        let steps = series.steps
        return Path { path in
            for (index, step) in steps.enumerated() {
                let point = CGPoint(x: width * step.along, y: y(step.pounds))
                if index == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: CGPoint(x: point.x, y: y(steps[index - 1].pounds)))
                    path.addLine(to: point)
                }
            }
        }
        .stroke(Tokens.Color.textSoft, style: StrokeStyle(lineWidth: TrendStyle.lineWidth, lineJoin: .round))
    }

    /// The rule over the picked bar, and its dot where the weight line passes it.
    private func mark(_ bar: WeightSeries.Bar, width: CGFloat) -> some View {
        let across = width * bar.centre
        return ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Tokens.Color.text)
                .opacity(TrendStyle.sessionRuleOpacity)
                .frame(width: TrendStyle.ruleWidth, height: TrendStyle.plotHeight)
                .offset(x: across - TrendStyle.ruleWidth / 2)
            if let pounds = series.pounds(at: bar.centre) {
                Circle()
                    .fill(Tokens.Color.text)
                    .frame(width: TrendStyle.pickedDot, height: TrendStyle.pickedDot)
                    .position(x: across, y: y(pounds))
            }
        }
    }

    private var legend: some View {
        HStack(spacing: TrendStyle.legendSpacing) {
            LegendItem("Weight") {
                Rectangle()
                    .fill(Tokens.Color.textSoft)
                    .frame(width: TrendStyle.legendSwatch, height: TrendStyle.lineWidth)
            }
            LegendItem("Reps") {
                RoundedRectangle(cornerRadius: Metric.barRadius)
                    .fill(Tokens.Color.chartSeriesDark)
                    .frame(width: Metric.repsSwatch.width, height: Metric.repsSwatch.height)
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// Pounds to points in the plot: the high line at the top, the low just above the tallest bar.
    private func y(_ pounds: Double) -> CGFloat {
        Metric.bottom - series.level(pounds) * (Metric.bottom - Metric.top)
    }
}
