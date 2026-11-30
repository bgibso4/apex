import ScreenModels
import SwiftUI

/// One session in a week's list: its day, its name, and "Today" at its right on the day itself. A session whose
/// day is behind is drawn grey. Design: APEX README, Program overview ("a row per session: day and date, name,
/// length or ✓ or Today"). The measurements are the overview demo's (design/export/app/program.dc.html).
struct SessionRow: View {
    let line: SessionLine

    private enum Metric {
        static let dayColumn: CGFloat = 58
        static let gap: CGFloat = 10
    }

    var body: some View {
        HStack(spacing: Metric.gap) {
            Text(line.day)
                .font(Tokens.Typography.helper)
                .foregroundStyle(Tokens.Color.textMuted)
                .frame(width: Metric.dayColumn, alignment: .leading)
            Text(line.name)
                .font(Tokens.Typography.cardName)
                .foregroundStyle(line.isPast ? Tokens.Color.textSecondary : Tokens.Color.text)
                .lineLimit(1)
            Spacer(minLength: 0)
            if let note = line.note {
                Text(note)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.accent)
            }
        }
        .frame(minHeight: Tokens.Size.tapTarget)
    }
}
