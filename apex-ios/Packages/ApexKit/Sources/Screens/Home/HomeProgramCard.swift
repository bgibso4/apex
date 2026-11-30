import ScreenModels
import SwiftUI

/// Home's Program card: "Program", where the run is at its right, and the program as a column per week. The whole
/// card opens the program's overview, so it has no button (home-decisions 20e).
/// Design: home-decisions turns 24 and 26 (24a; the header amended in turn 27: a grey "Program" eyebrow, "Week N
/// of M" at the right in 11/600; the program's name only in the subheader). The gap is the Home demo's
/// (design/export/app/home.dc.html). The demo's row of stats under the columns (Adherence · PRs · Sessions) waits
/// for sessions to be recorded.
struct HomeProgramCard: View {
    let card: ProgramCard

    private static let label = "Program"

    private enum Gap {
        static let labelToNote: CGFloat = 8
        static let headerToColumns: CGFloat = 14
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Gap.headerToColumns) {
                HStack(spacing: Gap.labelToNote) {
                    Eyebrow(text: Self.label)
                    Spacer(minLength: 0)
                    if let tag = card.tag {
                        Text(tag)
                            .font(Tokens.Typography.metricLabel)
                            .foregroundStyle(Tokens.Color.textMuted)
                            .lineLimit(1)
                    }
                }
                BlockColumns(blocks: card.blocks)
            }
        }
    }
}
