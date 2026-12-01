import ScreenModels
import SwiftUI

/// A workout's row in History: its session's name (and Moved), its sets with its PRs in moss, and its date on the
/// right, with the time under it on a day with two. Design: history-decisions, "Rows" and turn 9b; the History
/// demo's row (design/export/app/history.dc.html: `padding:12px 0`, `gap:12px`, the columns' `gap:3px`).
/// A tap does nothing until Session detail (segment 9), so it shows no press.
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
