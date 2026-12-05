import ScreenModels
import SwiftUI

/// Swap's Suggested, between the search and the list (`ExercisePicker.suggested`): the label over a line, then a row
/// each, edge to edge; drawn only while it has rows. A row: the name and why it fits; at the right the last numbers,
/// grey when never done, over when. One tap swaps. Design: APEX README, "Workout session, Swap"; the live demo's
/// Swap sheet (design/export/app/live.dc.html: the label `min-height:40px; padding:6px 20px 0`, a row
/// `min-height:58px; padding:0 20px` with a line under it, names 14/700, why 12/500, last 13/600, when 12/500).
struct SwapSuggestedList: View {
    let rows: [ExercisePicker.Suggestion]
    let pick: (ExercisePicker.Suggestion.ID) -> Void

    private enum Metric {
        static let listTop: CGFloat = 6
        static let labelHeight: CGFloat = 40
        static let labelTop: CGFloat = 6
        static let rowHeight: CGFloat = 58
        static let nameToLine: CGFloat = 2
        static let rowGap: CGFloat = 12
    }

    var body: some View {
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Eyebrow(text: "Suggested")
                    .padding(.top, Metric.labelTop)
                    .padding(.horizontal, Tokens.Spacing.screenPadding)
                    .frame(minHeight: Metric.labelHeight, alignment: .leading)
                Hairline(color: Tokens.Color.listLine)
                ForEach(rows) { row in
                    suggestedRow(row)
                    Hairline(color: Tokens.Color.listLine)
                }
            }
            .padding(.top, Metric.listTop)
            // Edge to edge, as the demo draws it: the sheet's content is inset by the screen's padding.
            .padding(.horizontal, -Tokens.Spacing.screenPadding)
        }
    }

    private func suggestedRow(_ row: ExercisePicker.Suggestion) -> some View {
        Button {
            pick(row.id)
        } label: {
            HStack(spacing: Metric.rowGap) {
                VStack(alignment: .leading, spacing: Metric.nameToLine) {
                    Text(row.name)
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.text)
                    Text(row.why)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textSecondary)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: Metric.nameToLine) {
                    Text(row.last)
                        .font(Tokens.Typography.value)
                        .foregroundStyle(row.when == nil ? Tokens.Color.textMuted : Tokens.Color.text)
                    if let when = row.when {
                        Text(when)
                            .font(Tokens.Typography.helper)
                            .foregroundStyle(Tokens.Color.textMuted)
                    }
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
            .frame(minHeight: Metric.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("picker.suggested.\(row.id)")
    }
}
