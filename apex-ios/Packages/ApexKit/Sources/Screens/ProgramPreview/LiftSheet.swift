import ScreenModels
import SwiftUI

/// A main lift's sheet: its weeks by block, a card per block with the block's scheme at its label's right; each
/// week's sets and reps, its percentage in dim grey, its weight. Design: APEX README, Program overview ("a lift
/// opens its sheet") and Program preview (15c). The row's measurements are the preview demo's
/// (design/export/app/preview.dc.html).
struct LiftSheet: View {
    let plan: LiftPlan

    private enum Metric {
        static let weekColumn: CGFloat = 64
        static let weightColumn: CGFloat = 56
        static let gap: CGFloat = 10
        static let schemeToDeload: CGFloat = 6
    }

    var body: some View {
        SheetFrame(title: plan.title, line: plan.line) {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
                ForEach(plan.blocks) { block in
                    VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                        SectionLabel(text: block.name, note: block.note)
                        Card(form: .rows) {
                            VStack(spacing: 0) {
                                ForEach(block.rows) { row in
                                    if row.id != block.rows.first?.id {
                                        Hairline()
                                    }
                                    week(row)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func week(_ row: LiftPlan.Row) -> some View {
        HStack(spacing: Metric.gap) {
            Text(row.week)
                .font(Tokens.Typography.value)
                .foregroundStyle(Tokens.Color.text)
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
                .foregroundStyle(Tokens.Color.text)
                .frame(minWidth: Metric.weightColumn, alignment: .trailing)
        }
        .monospacedDigit()
        .frame(minHeight: Tokens.Size.tapTarget)
    }
}
