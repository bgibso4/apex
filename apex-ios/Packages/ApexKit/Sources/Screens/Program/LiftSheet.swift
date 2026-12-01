import ScreenModels
import SwiftUI

/// A main lift's sheet: its weeks by block, a card per block with the block's scheme at its label's right; each
/// week's sets and reps, its percentage in dim grey, its weight. In a run this week's row is tinted and the weeks
/// behind it grey. Design: APEX README, Program overview ("a lift opens its sheet …, this week tinted") and Program
/// preview (15c). The row's measurements are the preview demo's (design/export/app/preview.dc.html).
struct LiftSheet: View {
    let plan: LiftPlan

    private enum Metric {
        static let weekColumn: CGFloat = 64
        static let weightColumn: CGFloat = 56
        static let gap: CGFloat = 10
        static let schemeToDeload: CGFloat = 6
        /// The demo pads a block's card 14 at its sides, not 16 (`padding:0 14px`).
        static let rowSides: CGFloat = 14
        static let padding = EdgeInsets.card(top: 0, bottom: 0, sides: rowSides)
        /// The card's corner inside its 1 pt border, where the tint ends.
        static let tintCorner = Tokens.Radius.card - 1
    }

    var body: some View {
        SheetFrame(title: plan.title, line: plan.line) {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
                ForEach(plan.blocks) { block in
                    VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                        SectionLabel(text: block.name, note: block.note)
                        Card(padding: Metric.padding) {
                            VStack(spacing: 0) {
                                ForEach(block.rows) { row in
                                    if row.id != block.rows.first?.id {
                                        Hairline()
                                    }
                                    week(row, in: block)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func week(_ row: LiftPlan.Row, in block: LiftPlan.Block) -> some View {
        HStack(spacing: Metric.gap) {
            Text(row.week)
                .font(Tokens.Typography.value)
                .foregroundStyle(row.fill == .current ? Tokens.Color.accent : color(of: row))
                .frame(width: Metric.weekColumn, alignment: .leading)
            HStack(spacing: Metric.schemeToDeload) {
                Text(row.scheme)
                    .font(Tokens.Typography.helper)
                if row.isDeload {
                    Text("Deload")
                        .font(Tokens.Typography.metricLabel)
                }
            }
            .foregroundStyle(Tokens.Color.textMuted)
            Spacer(minLength: 0)
            if let percent = row.percent {
                Text(percent)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textDim)
            }
            Text(row.value)
                .font(Tokens.Typography.value)
                .foregroundStyle(color(of: row))
                .frame(minWidth: Metric.weightColumn, alignment: .trailing)
        }
        .monospacedDigit()
        .frame(minHeight: Tokens.Size.tapTarget)
        .background {
            if row.fill == .current {
                // The tint runs to the inside of the card's border, and takes its corners where its row is the
                // card's first or last.
                UnevenRoundedRectangle(
                    topLeadingRadius: row.id == block.rows.first?.id ? Metric.tintCorner : 0,
                    bottomLeadingRadius: row.id == block.rows.last?.id ? Metric.tintCorner : 0,
                    bottomTrailingRadius: row.id == block.rows.last?.id ? Metric.tintCorner : 0,
                    topTrailingRadius: row.id == block.rows.first?.id ? Metric.tintCorner : 0
                )
                .fill(Tokens.Color.accentTint)
                .padding(.horizontal, -Metric.rowSides)
            }
        }
    }

    /// A week behind the run is grey; every other week has the text's own colour.
    private func color(of row: LiftPlan.Row) -> Color {
        row.fill == .done ? Tokens.Color.textSecondary : Tokens.Color.text
    }
}
