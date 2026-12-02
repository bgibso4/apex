import Core
import ScreenModels
import SwiftUI

/// A program as a picture, upright: a column per week, grouped by block, each block's name under a hairline as wide
/// as the block. Home's Program card. Every week's column has one width and a name never sets one; a name wider than
/// its block is drawn in its short form, or not at all (`Core.BarGroups`, `BlockNames`; Ben, 2026-11-30:
/// design/README.md, "Decided by Ben"). A program of one block shows no name.
/// Design: home-decisions turns 24 and 26 (24a: "one column per week … deload = half height"). The measurements
/// are the Home demo's (design/export/app/home.dc.html, `isFill` and `vNamesUnder`).
///
/// A column is its week's colour whole (`WeekBar.Fill.color`): behind the run, the week it is in, ahead. A week of
/// a run that has ended is filled from its foot, in moss, by the share of its sessions done (`WeekBar.Fill.logged`,
/// the Home demo's ended card); the active run's columns are not filled that way yet. The
/// columns are in place from the start: bars grow only on a program's own screen (design/README.md, "Decided on
/// the phone"). The design puts the names of five blocks or more in a row below (turn 19b): not built. No program
/// has five, and a name that does not fit under its block is not drawn (issue 131).
struct BlockColumns: View {
    let blocks: [ProgramCard.Block]

    /// Nonisolated: the layout reads them, and this module is main-actor by default.
    fileprivate nonisolated enum Metric {
        static let blockGap: CGFloat = 8
        static let columnGap: CGFloat = 4
        static let height: CGFloat = 44
        static let deloadHeight: CGFloat = 22
        static let radius: CGFloat = 3
        static let columnsToLine: CGFloat = 8
        static let line: CGFloat = 1
        static let lineToName: CGFloat = 6
    }

    var body: some View {
        let isNamed = blocks.count > 1
        BlockColumnsLayout(weeks: blocks.map(\.bars.count), forms: isNamed ? blocks.map(\.names.count) : nil) {
            ForEach(blocks.flatMap(\.bars), id: \.week) { bar in
                let height = bar.isDeload ? Metric.deloadHeight : Metric.height
                RoundedRectangle(cornerRadius: Metric.radius)
                    .fill(bar.fill.color)
                    .overlay(alignment: .bottom) {
                        if case .logged(let share) = bar.fill {
                            Rectangle()
                                .fill(Tokens.Color.moss)
                                .frame(height: height * share)
                        }
                    }
                    .clipShape(.rect(cornerRadius: Metric.radius))
                    .frame(height: height)
            }
            if isNamed {
                ForEach(blocks.indices, id: \.self) { _ in
                    Hairline()
                }
                BlockNames(blocks: blocks)
            }
        }
    }
}

/// Where `BlockColumns` puts what it draws: every week's column standing on one line, then under each block a
/// hairline and its name. Its children are the columns, in week order, then the hairlines and then the names in
/// their forms, in block order (`BlockNames`). The arithmetic is `Core.BarGroups`. Nonisolated, as `Layout` asks.
private nonisolated struct BlockColumnsLayout: Layout {
    /// The weeks in each block.
    let weeks: [Int]
    /// How many forms each block's name has. Nil when no hairlines and names follow the columns.
    let forms: [Int]?

    private typealias Metric = BlockColumns.Metric

    private var lineTop: CGFloat { Metric.height + Metric.columnsToLine }
    private var nameTop: CGFloat { lineTop + Metric.line + Metric.lineToName }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let nameHeight = names(in: subviews).map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
        return CGSize(
            width: proposal.replacingUnspecifiedDimensions().width,
            height: forms == nil ? Metric.height : nameTop + nameHeight
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let groups = BarGroups(
            counts: weeks, width: bounds.width, barGap: Metric.columnGap, groupGap: Metric.blockGap)
        // A deload's shorter column stands on the same line as the others.
        for (column, span) in zip(subviews, groups.bars) {
            column.place(
                at: CGPoint(x: bounds.minX + span.leading, y: bounds.minY + Metric.height),
                anchor: .bottomLeading,
                proposal: ProposedViewSize(width: span.width, height: nil)
            )
        }
        guard let forms else { return }
        for (line, span) in zip(subviews.dropFirst(groups.bars.count), groups.groups) {
            line.place(
                at: CGPoint(x: bounds.minX + span.leading, y: bounds.minY + lineTop),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: span.width, height: nil)
            )
        }
        BlockNames.place(
            names(in: subviews),
            forms: forms,
            under: groups,
            at: CGPoint(x: bounds.minX, y: bounds.minY + nameTop)
        )
    }

    /// The names: what follows the columns and the hairlines.
    private func names(in subviews: Subviews) -> Subviews.SubSequence {
        forms == nil ? subviews.dropFirst(subviews.count) : subviews.dropFirst(weeks.reduce(0, +) + weeks.count)
    }
}
