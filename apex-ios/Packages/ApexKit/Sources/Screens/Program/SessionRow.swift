import ScreenModels
import SwiftUI

/// One session in a week's list: its day, its name, and "Today" at its right on the day itself. A session whose
/// day is behind is drawn grey; one done has the demo's moss ✓ at its right as well (Ben, 2026-12-01). The whole row
/// opens the session's preview (overview-decisions turn 6: "a session previews"), or a done session's Session
/// detail (Ben, 2026-12-01), with no chevron: a row that opens something has none. Design: APEX README, Program
/// overview ("a row per session: day and date, name, length or ✓ or Today"). The measurements are the overview demo's
/// (design/export/app/program.dc.html). A tap shows the card press, as everything that opens a screen does (the lead's
/// default, 2026-12-01: the demo draws no press on a row).
struct SessionRow: View {
    let line: SessionLine
    let open: (SessionLine.ID) -> Void

    private enum Metric {
        static let dayColumn: CGFloat = 58
        static let gap: CGFloat = 10
    }

    var body: some View {
        Button {
            open(line.id)
        } label: {
            label
        }
        .buttonStyle(.cardPress)
    }

    private var label: some View {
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
            if line.workout != nil {
                // The demo's 16 px check, as a protocol's done circle draws it: a 14 pt glyph as heavy, smaller.
                Image(systemName: "checkmark")
                    .font(Tokens.Typography.cardName)
                    .imageScale(.small)
                    .foregroundStyle(Tokens.Color.moss)
            }
        }
        .frame(minHeight: Tokens.Size.tapTarget)
        .contentShape(.rect)
    }
}
