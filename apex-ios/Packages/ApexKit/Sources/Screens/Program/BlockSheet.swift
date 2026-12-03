import ScreenModels
import SwiftUI

/// A block's sheet: The plan, a row per fact, and in a run where the block stands at the label's right. As tall
/// as what it holds, as the demos draw it (design/export/app/preview.dc.html, program.dc.html). Design: APEX
/// README, Program preview ("a block opens The plan, no So far") and Program overview. The block a run is in has So
/// far above The plan: three centred stats, as the overview demo's Hypertrophy sheet draws them.
struct BlockSheet: View {
    let plan: BlockPlan

    /// So far's card: `padding:12px 0`; The plan's label under it: `margin:18px 2px 8px` (program.dc.html).
    private enum Metric {
        static let soFar = EdgeInsets.card(top: 12, bottom: 12, sides: 0)
        static let soFarToPlan: CGFloat = 18
    }

    var body: some View {
        SheetFrame(title: plan.title, line: plan.line, height: .content) {
            VStack(alignment: .leading, spacing: Metric.soFarToPlan) {
                if let soFar = plan.soFar {
                    VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                        SectionLabel(text: "So far", note: soFar.note)
                        Card(padding: Metric.soFar) { StatCells(stats: soFar.stats) }
                    }
                }
                thePlan
            }
        }
    }

    private var thePlan: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
            SectionLabel(text: "The plan", note: plan.note)
            Card(padding: .cardRows) {
                VStack(spacing: 0) {
                    ForEach(plan.rows, id: \.label) { row in
                        if row != plan.rows.first {
                            Hairline()
                        }
                        HStack(spacing: Tokens.Spacing.sectionLabelGap) {
                            Text(row.label)
                                .font(Tokens.Typography.helper)
                                .foregroundStyle(Tokens.Color.textSecondary)
                            Spacer(minLength: 0)
                            Text(row.value)
                                .font(Tokens.Typography.value)
                                .foregroundStyle(Tokens.Color.text)
                                .monospacedDigit()
                        }
                        .frame(minHeight: Tokens.Size.tapTarget)
                    }
                }
            }
        }
    }
}
