import ScreenModels
import SwiftUI

/// A block's sheet: The plan, a row per fact, and in a run where the block stands at the label's right. As tall
/// as what it holds, as the demos draw it (design/export/app/preview.dc.html, program.dc.html). Design: APEX
/// README, Program preview ("a block opens The plan, no So far") and Program overview. So far, for the block a run
/// is in, comes with the sessions it counts.
struct BlockSheet: View {
    let plan: BlockPlan

    var body: some View {
        SheetFrame(title: plan.title, line: plan.line, height: .content) {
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
}
