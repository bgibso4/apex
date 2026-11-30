import ScreenModels
import SwiftUI

/// The preview's top card: the goal, the one line, the program as bars with no progress, the week's days, then
/// Weeks and Level. Design: overview-decisions turns 13 (16a) and 11 (13b). The gaps are the preview demo's
/// (design/export/app/preview.dc.html).
struct PreviewTopCard: View {
    let model: ProgramPreviewModel

    private enum Gap {
        static let goalToLine: CGFloat = 6
        static let lineToBars: CGFloat = 16
        static let barsToDays: CGFloat = 14
        static let daysToStats: CGFloat = 14
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                Eyebrow(text: model.goal)
                Text(model.line)
                    .font(Tokens.Typography.lead)
                    .foregroundStyle(Tokens.Color.text)
                    .padding(.top, Gap.goalToLine)
                BlockBars(blocks: model.bars, growsIn: true)
                    .padding(.top, Gap.lineToBars)
                DayTiles(days: model.days)
                    .padding(.top, Gap.barsToDays)
                StatRow(stats: model.stats)
                    .padding(.top, Gap.daysToStats)
                    .padding(.horizontal, -Tokens.Spacing.cardPaddingHorizontal)
            }
        }
    }
}
