import ScreenModels
import SwiftUI

/// The overview's top card: the week the run is in and its block, the program as bars with its progress, the
/// week's days, then Started and Ends. Design: APEX README, Program overview; overview-decisions turns 6 (8a), 9
/// and 11 (13b). The gaps are the overview demo's (design/export/app/program.dc.html).
struct OverviewTopCard: View {
    let card: OverviewCard

    private enum Gap {
        static let headlineToNote: CGFloat = 8
        static let headlineToBars: CGFloat = 14
        static let barsToDays: CGFloat = 14
        static let daysToStats: CGFloat = 14
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: Gap.headlineToNote) {
                    Text(card.headline)
                        .font(Tokens.Typography.readout)
                        .tracking(Tokens.Typography.readoutTracking)
                        .foregroundStyle(Tokens.Color.text)
                    Text(card.note)
                        .font(Tokens.Typography.recordValue)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .lineLimit(1)
                }
                BlockBars(blocks: card.bars, growsIn: true)
                    .padding(.top, Gap.headlineToBars)
                DayTiles(days: card.days)
                    .padding(.top, Gap.barsToDays)
                StatRow(stats: card.stats)
                    .padding(.top, Gap.daysToStats)
                    .padding(.horizontal, -Tokens.Spacing.cardPaddingHorizontal)
            }
        }
    }
}
