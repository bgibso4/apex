import ScreenModels
import SwiftUI

/// A program as a picture: a bar per week, grouped by block, each block's name under its bars. A block is as wide
/// as its share of the weeks, and never narrower than its name. Design: APEX README, Programs and Program overview
/// ("a bar per week grouped by block (done grey, this week blue, deload weeks half height)"). The measurements and
/// the three greys are the Library demo's (design/export/app/library.dc.html); the grey of the week a paused run
/// stands in is the overview demo's (program.dc.html: the done grey at 55%).
///
/// The bars grow from the left when their screen arrives, one after another in week order. Design: APEX README,
/// Program screens motion ("week bars grow from the left once per visit") and Locked moments ("500ms, 40ms
/// stagger").
struct BlockBars: View {
    let blocks: [ProgramCard.Block]

    @Environment(\.arrivalDelay) private var arrivalDelay

    private enum Metric {
        static let blockGap: CGFloat = 10
        static let barGap: CGFloat = 3
        static let barHeight: CGFloat = 8
        static let deloadHeight: CGFloat = 4
        static let barRadius: CGFloat = 2
        static let barsToName: CGFloat = 6
    }

    var body: some View {
        Arrives { hasArrived in
            ProportionalRow(spacing: Metric.blockGap) {
                ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                    VStack(alignment: .leading, spacing: Metric.barsToName) {
                        HStack(spacing: Metric.barGap) {
                            ForEach(block.bars, id: \.week) { bar in
                                RoundedRectangle(cornerRadius: Metric.barRadius)
                                    .fill(color(of: bar.fill))
                                    .frame(height: bar.isDeload ? Metric.deloadHeight : Metric.barHeight)
                                    .animation(Tokens.Motion.chartBars.delay(delay(of: bar))) { bar in
                                        bar.scaleEffect(x: hasArrived ? 1 : 0, anchor: .leading)
                                    }
                            }
                        }
                        // No width of their own: the block's name alone says how narrow the block may get.
                        .frame(idealWidth: 0, maxWidth: .infinity, minHeight: Metric.barHeight)
                        Eyebrow(text: block.name)
                            .lineLimit(1)
                    }
                    .layoutWeight(Double(block.bars.count))
                }
            }
        }
    }

    /// When a bar starts to grow: the first when what holds the bars lets them, each week one stagger later.
    private func delay(of bar: WeekBar) -> TimeInterval {
        arrivalDelay + Double(bar.week - 1) * Tokens.Motion.Duration.chartBarStagger
    }

    private func color(of fill: WeekBar.Fill) -> Color {
        switch fill {
        case .done: Tokens.Color.barDone
        case .current: Tokens.Color.accent
        case .paused: Tokens.Color.barPaused
        case .upcoming: Tokens.Color.barUpcoming
        case .plain: Tokens.Color.barPlain
        }
    }
}
