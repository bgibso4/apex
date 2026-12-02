import ScreenModels
import SwiftUI

/// History's quick pills, on one line: All · PRs · Upper · Lower · Runs, one on. Design: history-decisions,
/// "Search + quick pills" ("Pills fit on one line, no sideways scroll"); the History demo's pills
/// (design/export/app/history.dc.html: `min-height:32px`, `padding:0 12px`, 12/600, a 1 px border, `gap:6px`;
/// the accent's outline and tint when on, the lighter border and grey text when off). A pick plays the selection
/// haptic (APEX README, Haptics: "History quick pills and filter options").
struct QuickPillsRow: View {
    @Binding var pill: QuickPill

    private enum Metric {
        static let height: CGFloat = 32
        static let sidePadding: CGFloat = 12
        static let gap: CGFloat = 6
        static let outline: CGFloat = 1
    }

    var body: some View {
        HStack(spacing: Metric.gap) {
            ForEach(QuickPill.allCases, id: \.self) { candidate in
                let isOn = candidate == pill
                Button {
                    pill = candidate
                } label: {
                    Text(candidate.name)
                        .font(Tokens.Typography.footnote)
                        .foregroundStyle(isOn ? Tokens.Color.accent : Tokens.Color.textSecondary)
                        .padding(.horizontal, Metric.sidePadding)
                        .frame(minHeight: Metric.height)
                        .background(isOn ? Tokens.Color.accentTint : .clear, in: .capsule)
                        .overlay {
                            Capsule().strokeBorder(
                                isOn ? Tokens.Color.accent : Tokens.Color.borderTop, lineWidth: Metric.outline)
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sensoryFeedback(.selection, trigger: pill)
    }
}
