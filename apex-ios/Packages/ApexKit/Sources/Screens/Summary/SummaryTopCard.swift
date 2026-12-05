import ScreenModels
import SwiftUI

/// The Program summary's top card (summary-decisions 2a, Locked): a plain card, no moss border or glow (turn 2), with
/// "Sessions" and the run's dates, sessions done of those planned as the hero, Home's phase bar, then Adherence ·
/// PRs · Best streak, each column's value over its label from the left, and "Replay the story" at its foot, Tonal as
/// the lone lesser action on a card (decisions 2026-12-04-past-programs; h-summary-past-run). The measurements are
/// the demo's (design/export/app/summary.dc.html).
struct SummaryTopCard: View {
    let top: ProgramSummary.Top
    let replay: () -> Void

    private enum Metric {
        /// `padding:16px`.
        static let card = EdgeInsets.card(top: 16, bottom: 16)
        /// The hero's `margin:6px 0 14px`.
        static let heroTop: CGFloat = 6
        static let heroBottom: CGFloat = 14
        /// The stats' `margin-top:14px`, then `padding-top:12px` under their `border-top`.
        static let barsToStats: CGFloat = 14
        static let hairlineToStats: CGFloat = 12
        /// A stat's `gap:2px`.
        static let valueToLabel: CGFloat = 2
        /// The button 16 under the stats (h-summary-past-run: 957 px under the labels' 905, at 3×).
        static let statsToReplay: CGFloat = 16
    }

    var body: some View {
        Card(padding: Metric.card) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Eyebrow(text: "Sessions")
                    Spacer(minLength: Tokens.Spacing.sectionLabelGap)
                    Eyebrow(text: top.dates)
                }
                let planned = Text(" / \(top.planned)")
                    .font(Tokens.Typography.programName)
                    .foregroundStyle(Tokens.Color.textMuted)
                Text("\(top.done)\(planned)")
                    .font(Tokens.Typography.heroNumeral)
                    .tracking(Tokens.Typography.heroNumeralTracking)
                    .foregroundStyle(Tokens.Color.text)
                    .padding(.top, Metric.heroTop)
                    .padding(.bottom, Metric.heroBottom)
                BlockBars(blocks: top.blocks)
                Hairline()
                    .padding(.top, Metric.barsToStats)
                HStack(alignment: .top, spacing: 0) {
                    ForEach(top.stats, id: \.label) { stat in
                        VStack(alignment: .leading, spacing: Metric.valueToLabel) {
                            Text(stat.text)
                                .font(Tokens.Typography.recordValue)
                                .foregroundStyle(Tokens.Color.text)
                            Eyebrow(text: stat.label)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.top, Metric.hairlineToStats)
                Button("Replay the story", action: replay)
                    .buttonStyle(.tonal)
                    .padding(.top, Metric.statsToReplay)
            }
        }
    }
}
