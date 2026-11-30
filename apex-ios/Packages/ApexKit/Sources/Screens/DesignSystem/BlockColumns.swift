import Core
import ScreenModels
import SwiftUI

/// A program as a picture, upright: a column per week, grouped by block, each block's name under a hairline as wide
/// as the block. Home's Program card. Every week's column has one width and a name never sets one (`Core.BarGroups`;
/// Ben, 2026-11-30: design/README.md, "Decided by Ben"). A program of one block shows no name.
/// Design: home-decisions turns 24 and 26 (24a: "one column per week … deload = half height"). The measurements
/// are the Home demo's (design/export/app/home.dc.html, `isFill` and `vNamesUnder`).
///
/// A column is its week's colour whole (`WeekBar.Fill.color`): behind the run, the week it is in, ahead. The
/// design fills a column by the share of the week's sessions done, in moss; nothing records a session yet. The
/// columns are in place from the start: bars grow only on a program's own screen (design/README.md, "Decided on
/// the phone"). Five blocks or more put their names in a row below (turn 19b): not built, no program has five.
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
        BlockColumnsLayout(weeks: blocks.map(\.bars.count), isNamed: isNamed) {
            ForEach(blocks.flatMap(\.bars), id: \.week) { bar in
                RoundedRectangle(cornerRadius: Metric.radius)
                    .fill(bar.fill.color)
                    .frame(height: bar.isDeload ? Metric.deloadHeight : Metric.height)
            }
            if isNamed {
                ForEach(blocks.indices, id: \.self) { _ in
                    Hairline()
                }
                ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                    Eyebrow(text: block.name)
                        .lineLimit(1)
                }
            }
        }
    }
}

/// Where `BlockColumns` puts what it draws: every week's column standing on one line, then under each block a
/// hairline and its name. Its children are the columns, in week order, then the hairlines and then the names, in
/// block order. The arithmetic is `Core.BarGroups`. Nonisolated, as `Layout` asks.
private nonisolated struct BlockColumnsLayout: Layout {
    /// The weeks in each block.
    let weeks: [Int]
    /// Whether the blocks' hairlines and names follow the columns.
    let isNamed: Bool

    private typealias Metric = BlockColumns.Metric

    private var lineTop: CGFloat { Metric.height + Metric.columnsToLine }
    private var nameTop: CGFloat { lineTop + Metric.line + Metric.lineToName }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let nameHeight = names(in: subviews).map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
        return CGSize(
            width: proposal.replacingUnspecifiedDimensions().width,
            height: isNamed ? nameTop + nameHeight : Metric.height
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
        guard isNamed else { return }
        for (line, span) in zip(subviews.dropFirst(groups.bars.count), groups.groups) {
            line.place(
                at: CGPoint(x: bounds.minX + span.leading, y: bounds.minY + lineTop),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: span.width, height: nil)
            )
        }
        let names = names(in: subviews)
        let spans = groups.names(widths: names.map { Double($0.sizeThatFits(.unspecified).width) })
        for (name, span) in zip(names, spans) {
            name.place(
                at: CGPoint(x: bounds.minX + span.leading, y: bounds.minY + nameTop),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: span.width, height: nil)
            )
        }
    }

    /// The names: what follows the columns and the hairlines.
    private func names(in subviews: Subviews) -> Subviews.SubSequence {
        isNamed ? subviews.dropFirst(weeks.reduce(0, +) + weeks.count) : subviews.dropFirst(subviews.count)
    }
}
