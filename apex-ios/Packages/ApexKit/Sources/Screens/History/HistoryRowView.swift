import ScreenModels
import SwiftUI

/// A workout's row in History: its session's name (and Moved), its sets with its PRs in moss, the runs folded into it,
/// and its date on the right, with the time under it on a day with two. A run's own row is the same row: "Run", its
/// distance and time, its date. Design: history-decisions, "Rows" and turn 9b; the History
/// demo's row (design/export/app/history.dc.html: `padding:12px 0`, `gap:12px`, the columns' `gap:3px`).
/// A tap opens its Session detail (`HistoryGroupView`).
struct HistoryRowView: View {
    let row: HistoryRow

    private enum Metric {
        static let rowPadding: CGFloat = 12
        static let columnGap: CGFloat = 12
        static let lineGap: CGFloat = 3
        static let titleToTag: CGFloat = 8
    }

    var body: some View {
        HStack(alignment: .top, spacing: Metric.columnGap) {
            VStack(alignment: .leading, spacing: Metric.lineGap) {
                HStack(spacing: Metric.titleToTag) {
                    Text(row.title)
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.text)
                    if row.isMoved { Tag(text: "Moved", isQuiet: true) }
                }
                Text(
                    "\(Text(row.sets))\(Text(row.records.map { " · \($0)" } ?? "").foregroundStyle(Tokens.Color.moss))"
                )
                .font(Tokens.Typography.footnote)
                .foregroundStyle(Tokens.Color.textSecondary)
                // The day's runs folded into its first workout (History Demo `:65`, 12/500): a line each.
                ForEach(Array(row.cardio.enumerated()), id: \.offset) { _, line in
                    CardioLineText(line: line).font(Tokens.Typography.helper)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: Metric.lineGap) {
                Text(row.date)
                if let time = row.time { Text(time) }
            }
            .font(Tokens.Typography.footnote)
            .foregroundStyle(Tokens.Color.textMuted)
        }
        .padding(.vertical, Metric.rowPadding)
    }
}
