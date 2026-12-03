import ScreenModels
import SwiftUI

/// A run's row: the day's tile, then where and how far over its time, pace and pains (run-decisions 9a).
/// Design: design/export/app/run.dc.html (`padding:10px 0;gap:12px`; the tile `width:36px`, the day `font-size:18px;
/// line-height:1.1`; the lines `gap:3px`).
struct RunRowView: View {
    let row: RunRow

    private enum Metric {
        static let vertical: CGFloat = 10
        static let tileToText: CGFloat = 12
        static let tile: CGFloat = 36
        static let lines: CGFloat = 3
    }

    var body: some View {
        HStack(spacing: Metric.tileToText) {
            VStack(spacing: 0) {
                Eyebrow(text: row.weekday)
                Text(row.dayOfMonth)
                    .font(Tokens.Typography.tileDay)
                    .foregroundStyle(Tokens.Color.text)
            }
            .frame(width: Metric.tile)
            VStack(alignment: .leading, spacing: Metric.lines) {
                Text(row.title)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.text)
                Text(row.detail)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Metric.vertical)
    }
}
