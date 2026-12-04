import ScreenModels
import SwiftUI

/// A Run trend's graph: a mark a week (a bar, or a dot for pace) under the white 4-week average line, or for Pain
/// its two lines, After dotted (run-decisions 26a, 28b). Drawn in SwiftUI, as every chart of `Screens/Charts/`.
/// Design: design/export/app/run.dc.html, the tab's tiles (`height:40px`; a bar `width:70%` of its week,
/// `border-radius:1.5px`, `#3A3D45`; a dot 4 pt, `#55575F`; the line `stroke-width="1.8"`, After `#A4A5AC` with
/// `stroke-dasharray="0.1 3.5"`). On Trends (`Look.graph`) the plot is its graph's height, a dot 5 and the line 2, and
/// the picked week (8a) is drawn: its bar white, its dot 8 and white in a 2 pt ring of the card, a rule through it
/// from 6 above the plot (`width:1px;background:rgba(237,238,240,0.45);top:-6px`). A change of range moves and
/// resizes every mark and morphs the lines, with whatever animation the change carries (Trends: motion u1, u2), as
/// Progress's `BarsChart` does.
struct RunTrendChart: View {
    let chart: RunChart
    var look = Look.tile

    /// The sizes the plot is drawn at: a tab's tile's, or a graph's on Trends.
    struct Look {
        let height: CGFloat
        let dot: CGFloat
        let lineWidth: CGFloat

        /// The tab's tiles: `height:40px`, a dot 4, the line 1.8.
        static let tile = Self(height: SparkChart.height, dot: 4, lineWidth: 1.8)

        /// A graph on Trends, `height` tall: a dot 5 (`width:5px`), the line 2 (`stroke-width="2"`).
        static func graph(height: CGFloat) -> Self { Self(height: height, dot: 5, lineWidth: 2) }
    }

    private enum Metric {
        static let barShare: CGFloat = 0.7
        static let corner: CGFloat = 1.5
        static let dash: [CGFloat] = [0.1, 3.5]
        /// The picked dot: `width:8px`, ringed `0 0 0 2px #101216`.
        static let pickedDot: CGFloat = 8
        static let pickedRing: CGFloat = 2
        static let ruleWidth: CGFloat = 1
        static let ruleAbove: CGFloat = 6
        static let ruleOpacity = 0.45
        /// Room for more weeks than 6M or 1Y draws, as `BarsChart`'s: a week's mark keeps its identity across a
        /// change of range, and one with fewer weeks folds its spare marks into the right edge.
        static let slots = 54
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let slot = size.width / CGFloat(max(chart.levels.count, chart.lines.first?.count ?? 0, 1))
            ZStack(alignment: .bottomLeading) {
                if let picked = chart.picked {
                    Rectangle()
                        .fill(Tokens.Color.text.opacity(Metric.ruleOpacity))
                        .frame(width: Metric.ruleWidth, height: size.height + Metric.ruleAbove)
                        .offset(x: slot * (CGFloat(picked) + 0.5) - Metric.ruleWidth / 2)
                }
                if chart.marks != .none {
                    ForEach(0..<max(Metric.slots, chart.levels.count), id: \.self) { index in
                        mark(at: index, slot: slot, in: size)
                    }
                }
                ForEach(Array(chart.lines.enumerated()), id: \.offset) { index, line in
                    PlottedLine(points(line))
                        .stroke(
                            index == 0 ? Tokens.Color.text : Tokens.Color.chartSeries,
                            style: index == 0
                                ? StrokeStyle(lineWidth: look.lineWidth, lineCap: .round, lineJoin: .round)
                                : StrokeStyle(
                                    lineWidth: look.lineWidth, lineCap: .round, lineJoin: .round, dash: Metric.dash)
                        )
                }
            }
            .frame(width: size.width, height: size.height, alignment: .bottomLeading)
        }
        .frame(height: look.height)
    }

    /// Week `index`'s mark: none drawn for a week with nothing to mark, and a slot past the weeks shown folded at
    /// the right edge.
    @ViewBuilder private func mark(at index: Int, slot: CGFloat, in size: CGSize) -> some View {
        let isWeek = index < chart.levels.count
        let level = isWeek ? chart.levels[index] : nil
        let centre = isWeek ? slot * (CGFloat(index) + 0.5) : size.width
        let isPicked = index == chart.picked
        switch chart.marks {
        case .bars:
            let width = isWeek ? slot * Metric.barShare : 0
            RoundedRectangle(cornerRadius: Metric.corner)
                .fill(isPicked ? Tokens.Color.text : Tokens.Color.ringPlanned)
                .frame(width: width, height: size.height * (level ?? 0))
                .leaves(when: level == nil)
                .offset(x: centre - width / 2)
        case .dots:
            let dot = isPicked ? Metric.pickedDot : look.dot
            Circle()
                .fill(isPicked ? Tokens.Color.text : Tokens.Color.chartDot)
                .frame(width: dot, height: dot)
                .background {
                    if isPicked {
                        // The demo's `box-shadow` ring is a disc of the card under the dot: no shadow is drawn.
                        Circle()
                            .fill(Tokens.Color.cardBase)
                            .frame(width: dot + 2 * Metric.pickedRing, height: dot + 2 * Metric.pickedRing)
                    }
                }
                .leaves(when: level == nil)
                .offset(x: centre - dot / 2, y: -(size.height * (level ?? 0) - dot / 2))
        case .none:
            EmptyView()
        }
    }

    /// A level a week, each over its week's middle.
    private func points(_ line: [Double]) -> [(across: Double, height: Double)] {
        let slot = 1 / Double(max(line.count, 1))
        return line.enumerated().map { index, level in ((Double(index) + 0.5) * slot, level) }
    }
}

extension View {
    /// Clear while `isGone`; a mark leaving is gone early in a morph (`Tokens.Motion.quick`), as `BarsChart`'s, so
    /// the spare marks folding into the right edge are not a crowd mid-way.
    fileprivate func leaves(when isGone: Bool) -> some View {
        transaction { change in
            if isGone, change.animation != nil { change.animation = Tokens.Motion.quick }
        } body: { view in
            view.opacity(isGone ? 0 : 1)
        }
    }
}

/// Pain's key under its graph: During, a short solid line, and After, a dotted one (28b).
/// Design: the tile's foot (`width:10px`, `border-top:2px`, `margin-right:4px`).
struct PainLegend: View {
    private enum Metric {
        static let swatch: CGFloat = 10
        static let swatchWidth: CGFloat = 2
        static let swatchToWord: CGFloat = 4
        /// After's `border-top:2px dotted`: a 2 pt dot, a 2 pt gap.
        static let dots: [CGFloat] = [2, 2]
        /// "During &nbsp; ": two spaces of the 11 pt line.
        static let between: CGFloat = 6
    }

    var body: some View {
        HStack(spacing: Metric.between) {
            item("During", dotted: false)
            item("After", dotted: true)
        }
    }

    private func item(_ word: String, dotted: Bool) -> some View {
        HStack(spacing: Metric.swatchToWord) {
            Path { path in
                path.move(to: .zero)
                path.addLine(to: CGPoint(x: Metric.swatch, y: 0))
            }
            .stroke(
                dotted ? Tokens.Color.chartSeries : Tokens.Color.text,
                style: StrokeStyle(lineWidth: Metric.swatchWidth, dash: dotted ? Metric.dots : [])
            )
            .frame(width: Metric.swatch, height: Metric.swatchWidth)
            Text(word)
        }
    }
}
