import ScreenModels
import SwiftUI

/// Home's Program card: the program's name, where the run is at its right, and the program as a column per week.
/// The whole card opens the program's overview, so it has no button (home-decisions 20e).
/// Design: home-decisions turns 24 and 26 (24a; the header amended in turn 27: a grey eyebrow, "Week N of M" at
/// the right in 11/600). The eyebrow is the program's name where the demo writes "Program" (Ben, 2026-11-30: "It
/// doesn't say the program name. It just says program. This is weird": design/README.md, "Decided by Ben"); the
/// demo itself names the program there once it has ended. The gap is the Home demo's
/// (design/export/app/home.dc.html). Under the columns, the demo's stat row (24a: Adherence · PRs · Sessions).
struct HomeProgramCard: View {
    let card: ProgramCard
    /// At the header's right: where the run is, or how long it ran (`HomeRun.programNote`).
    let note: String?
    /// Adherence · PRs · Sessions (`HomeRun.stats`, `HomeEndedRun.stats`).
    let stats: [Stat]

    /// The Home demo's (`showStats`: `margin-top:16px;padding-top:14px`, `gap:8px`, `gap:3px`).
    private enum Gap {
        static let labelToNote: CGFloat = 8
        static let headerToColumns: CGFloat = 14
        static let columnsToStats: CGFloat = 16
        static let hairlineToStats: CGFloat = 14
        static let betweenStats: CGFloat = 8
        static let valueToLabel: CGFloat = 3
    }

    /// The Home demo pads this card 16 all round (`padding:16px`), where the README's is 14 × 16.
    private static let padding = EdgeInsets.card(top: 16, bottom: 16)

    var body: some View {
        Card(padding: Self.padding) {
            VStack(alignment: .leading, spacing: Gap.headerToColumns) {
                HStack(spacing: Gap.labelToNote) {
                    Eyebrow(text: card.name)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    if let note {
                        // The name gives way first: the note is never cut (the demo's `white-space:nowrap`).
                        Text(note)
                            .layoutPriority(1)
                            .font(Tokens.Typography.metricLabel)
                            .foregroundStyle(Tokens.Color.textMuted)
                            .lineLimit(1)
                    }
                }
                BlockColumns(blocks: card.blocks)
                    .padding(.bottom, Gap.columnsToStats - Gap.headerToColumns)
                VStack(spacing: Gap.hairlineToStats) {
                    Hairline()
                    HStack(alignment: .top, spacing: Gap.betweenStats) {
                        ForEach(stats, id: \.label) { stat in
                            VStack(alignment: .leading, spacing: Gap.valueToLabel) {
                                Text(stat.value)
                                    .font(Tokens.Typography.statValue)
                                    .foregroundStyle(Tokens.Color.text)
                                Text(stat.label)
                                    .font(Tokens.Typography.body)
                                    .foregroundStyle(Tokens.Color.textSecondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
        }
    }
}
