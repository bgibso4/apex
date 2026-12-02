import Core
import ScreenModels
import SwiftUI

/// A program as a picture: a bar per week, grouped by block, each block's name under its bars. Every week's bar has
/// one width, so a block is exactly as wide as its share of the weeks; a name never sets a width, and one wider than
/// its block is drawn in its short form, or not at all (`Core.BarGroups`, `BlockNames`; Ben, 2026-11-30:
/// design/README.md, "Decided by Ben"). Design: APEX README, Programs and Program overview ("a bar per week grouped
/// by block (done grey, this week blue, deload weeks half height)"). The measurements are the Library demo's
/// (design/export/app/library.dc.html); a week's colour is `WeekBar.Fill.color`, and a week of a finished run is
/// filled from the left in moss by its share done (`WeekBar.Fill.logged`; Home Explorations 15a, 17a: Home's
/// celebration card).
///
/// On a program's own screen the bars grow from the left when the screen arrives, one after another in week order;
/// on a card in a list they are in place from the start (Ben, 2026-11-30: design/README.md, "Decided on the
/// phone"). Design: APEX README, Program screens motion ("week bars grow from the left once per visit") and Locked
/// moments ("500ms, 40ms stagger").
struct BlockBars: View {
    let blocks: [ProgramCard.Block]
    /// Whether the bars grow from the left as their screen arrives.
    var growsIn = false

    /// Nonisolated: the layout reads them, and this module is main-actor by default.
    fileprivate nonisolated enum Metric {
        static let blockGap: CGFloat = 10
        static let barGap: CGFloat = 3
        static let barHeight: CGFloat = 8
        static let deloadHeight: CGFloat = 4
        static let barRadius: CGFloat = 2
        static let barsToName: CGFloat = 6
    }

    var body: some View {
        Arrives { hasArrived in
            BlockBarsLayout(weeks: blocks.map(\.bars.count), forms: blocks.map(\.names.count)) {
                ForEach(blocks.flatMap(\.bars), id: \.week) { bar in
                    RoundedRectangle(cornerRadius: Metric.barRadius)
                        .fill(bar.fill.color)
                        .overlay(alignment: .leading) {
                            // A week of a finished run, filled from the left in moss by its share done.
                            if case .logged(let share) = bar.fill {
                                Rectangle()
                                    .fill(Tokens.Color.moss)
                                    .scaleEffect(x: share, anchor: .leading)
                            }
                        }
                        .clipShape(.rect(cornerRadius: Metric.barRadius))
                        .frame(height: bar.isDeload ? Metric.deloadHeight : Metric.barHeight)
                        .animation(Tokens.Motion.chartBars.delay(delay(of: bar))) { bar in
                            bar.scaleEffect(x: hasArrived || !growsIn ? 1 : 0, anchor: .leading)
                        }
                }
                BlockNames(blocks: blocks)
            }
        }
    }

    /// When a bar starts to grow: each week one stagger after the week before.
    private func delay(of bar: WeekBar) -> TimeInterval {
        Double(bar.week - 1) * Tokens.Motion.Duration.chartBarStagger
    }
}

/// Where `BlockBars` puts what it draws: every week's bar in one row, then each block's name under its bars. Its
/// children are the bars, in week order, then the names in their forms, in block order (`BlockNames`). The
/// arithmetic is `Core.BarGroups`. Nonisolated, as `Layout` asks: this module is main-actor by default.
private nonisolated struct BlockBarsLayout: Layout {
    /// The weeks in each block.
    let weeks: [Int]
    /// How many forms each block's name has.
    let forms: [Int]

    private typealias Metric = BlockBars.Metric

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let nameHeight = names(in: subviews).map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
        return CGSize(
            width: proposal.replacingUnspecifiedDimensions().width,
            height: Metric.barHeight + Metric.barsToName + nameHeight
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let groups = BarGroups(
            counts: weeks, width: bounds.width, barGap: Metric.barGap, groupGap: Metric.blockGap)
        // A deload's shorter bar sits on the middle of the row, as the demo draws it.
        for (bar, span) in zip(subviews, groups.bars) {
            bar.place(
                at: CGPoint(x: bounds.minX + span.leading, y: bounds.minY + Metric.barHeight / 2),
                anchor: .leading,
                proposal: ProposedViewSize(width: span.width, height: nil)
            )
        }
        BlockNames.place(
            names(in: subviews),
            forms: forms,
            under: groups,
            at: CGPoint(x: bounds.minX, y: bounds.minY + Metric.barHeight + Metric.barsToName)
        )
    }

    private func names(in subviews: Subviews) -> Subviews.SubSequence {
        subviews.dropFirst(weeks.reduce(0, +))
    }
}
