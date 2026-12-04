import ScreenModels
import SwiftUI

/// A run's workouts in History: its solid header (the program and its first day, the count at the right), then its
/// cards, a block's opening under its dotted label. Design: history-decisions, "Grouping" and 2a; the History
/// demo's groups (design/export/app/history.dc.html: the group `gap:8px`, `margin-top:6px`; a header's `gap:8px`,
/// `padding:0 4px`; a block label's `padding:6px 4px 0`; a later card's `margin-top:4px`).
struct HistoryGroupView: View {
    let group: HistoryGroup
    /// A row's tap: its Session detail.
    let open: (HistoryRow) -> Void

    private enum Metric {
        static let gap: CGFloat = 8
        static let top: CGFloat = 6
        static let labelInset: CGFloat = 4
        static let blockTop: CGFloat = 6
        static let laterCard: CGFloat = 4
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Metric.gap) {
            HStack(alignment: .center, spacing: Metric.gap) {
                Text(group.title)
                    .font(Tokens.Typography.eyebrow)
                    .tracking(Tokens.Typography.eyebrowTracking)
                    .textCase(.uppercase)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .fixedSize()
                Hairline()
                if let count = group.count {
                    Text(count)
                        .font(Tokens.Typography.metricLabel)
                        .foregroundStyle(Tokens.Color.textMuted)
                        .fixedSize()
                }
            }
            .padding(.horizontal, Metric.labelInset)
            ForEach(group.cards) { card in
                if let label = card.label {
                    blockLabel(label)
                }
                Card(padding: .cardRows) {
                    VStack(spacing: 0) {
                        ForEach(Array(card.rows.enumerated()), id: \.element.id) { index, row in
                            if index > 0 { Hairline() }
                            // The card press every card takes (Ben, 2026-12-03, on the phone: "We probably should
                            // align the clicks together").
                            if row.workoutID != nil {
                                Button {
                                    open(row)
                                } label: {
                                    HistoryRowView(row: row).contentShape(.rect)
                                }
                                .buttonStyle(.cardPress)
                            } else {
                                // A run's own row: no press until it can open the run (HistoryModel.open).
                                HistoryRowView(row: row)
                            }
                        }
                    }
                }
                .padding(.top, card.label == nil && card.id > 0 ? Metric.laterCard : 0)
            }
        }
        .padding(.top, Metric.top)
    }

    private func blockLabel(_ label: String) -> some View {
        RuledLabel(text: label)
            .padding(.horizontal, Metric.labelInset)
            .padding(.top, Metric.blockTop)
    }
}
