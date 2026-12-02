import ScreenModels
import SwiftUI

/// A row of All exercises (r2a): the name, the last day under it, the best at the right. Design: the All
/// Exercises Demo's row (design/export/app/exercises.dc.html: `min-height:56px`, `gap:10px`,
/// `padding:8px 14px 8px 0`; the name 14/700, its line 12/500 grey `margin-top:2px`; the best 15/700 in the second
/// grey, its unit 12/500 `margin-left:3px`).
struct ExerciseRowView: View {
    let row: ExerciseRow

    private enum Metric {
        static let height: CGFloat = 56
        static let gap: CGFloat = 10
        static let vertical: CGFloat = 8
        static let trailing: CGFloat = 14
        static let line: CGFloat = 2
        static let unit: CGFloat = 3
    }

    var body: some View {
        HStack(spacing: Metric.gap) {
            VStack(alignment: .leading, spacing: Metric.line) {
                Text(row.name)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.text)
                    .lineLimit(1)
                Text(row.line)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let best = row.best {
                HStack(alignment: .firstTextBaseline, spacing: Metric.unit) {
                    Text(best.value)
                        .font(Tokens.Typography.recordValue)
                        .foregroundStyle(Tokens.Color.textSecondary)
                    if let unit = best.unit {
                        Text(unit)
                            .font(Tokens.Typography.helper)
                            .foregroundStyle(Tokens.Color.textMuted)
                    }
                }
            }
        }
        .padding(.vertical, Metric.vertical)
        .padding(.trailing, Metric.trailing)
        .frame(minHeight: Metric.height)
    }
}
