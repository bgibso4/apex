import ScreenModels
import SwiftUI

/// Progression's Accessories sheet: a row an accessory, under the block the run is in, its change since the run
/// began at the right. Large, as the overview demo's sheet scrolls its list (design/export/Program Overview
/// Demo.dc.html, the Accessories sheet; overview-decisions 10b).
struct AccessoriesSheet: View {
    let plan: AccessoriesPlan

    var body: some View {
        SheetFrame(title: plan.title, line: plan.line, height: .large) {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                SectionLabel(text: plan.label, note: plan.note)
                Card(padding: .cardRows) {
                    VStack(spacing: 0) {
                        ForEach(plan.rows) { row in
                            if row.id != plan.rows.first?.id {
                                Hairline()
                            }
                            ProgressionRow(title: row.name, line: row.line) {
                                if let change = row.change {
                                    Text(change)
                                        .font(Tokens.Typography.helper)
                                        .foregroundStyle(Tokens.Color.textSecondary)
                                        .monospacedDigit()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
