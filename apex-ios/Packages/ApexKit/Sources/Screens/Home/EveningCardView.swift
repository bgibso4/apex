import ScreenModels
import SwiftUI

/// Home's Today once the day's workout is done: the earned card, centred, with "✓ Session complete" in moss, the
/// session's name, the day and Time · Sets · PR in neutral ink, so they sit under the title and do not compete with
/// the recovery number. No chevron and no button: Home makes the whole card the button. Design: Home Explorations
/// 13c (Locked, "lighter stats"), whose CSS the constants cite.
struct EveningCardView: View {
    let card: EveningCard

    private enum Metric {
        /// `padding:20px 16px 16px`.
        static let card = EdgeInsets.card(top: 20, bottom: 16)
        /// `margin-top:8px` above the name.
        static let eyebrowToTitle: CGFloat = 8
        /// `margin-top:4px` above the day.
        static let titleToDate: CGFloat = 4
        /// `margin-top:16px` above the stats.
        static let dateToStats: CGFloat = 16
        /// `gap:3px` between a stat's value and its label.
        static let valueToLabel: CGFloat = 3
        /// The 1 px `border-left` between stats.
        static let divider: CGFloat = 1
    }

    var body: some View {
        Card(padding: Metric.card, isEarned: true) {
            VStack(spacing: 0) {
                Text(card.eyebrow)
                    .font(Tokens.Typography.eyebrow)
                    .tracking(Tokens.Typography.eyebrowTracking)
                    .textCase(.uppercase)
                    .foregroundStyle(Tokens.Color.moss)
                Text(card.title)
                    .font(Tokens.Typography.earnedTitle)
                    .tracking(Tokens.Typography.earnedTitleTracking)
                    .foregroundStyle(Tokens.Color.text)
                    .multilineTextAlignment(.center)
                    .padding(.top, Metric.eyebrowToTitle)
                Text(card.date)
                    .font(Tokens.Typography.value)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .padding(.top, Metric.titleToDate)
                stats
                    .padding(.top, Metric.dateToStats)
            }
            .frame(maxWidth: .infinity)
        }
    }

    /// Each stat a third of the card, a hairline between them.
    private var stats: some View {
        HStack(spacing: 0) {
            ForEach(Array(card.stats.enumerated()), id: \.element.label) { index, stat in
                if index > 0 {
                    Rectangle()
                        .fill(Tokens.Color.border)
                        .frame(width: Metric.divider)
                }
                VStack(spacing: Metric.valueToLabel) {
                    value(of: stat)
                    Eyebrow(text: stat.label)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// "54 min", "1 h 23 m": all at the stat's own size and ink, as 13c draws "54:12".
    private func value(of stat: SummaryStat) -> some View {
        let text = stat.parts.map { part in
            switch part {
            case .number(let number), .unit(let number): number
            }
        }
        return Text(text.joined())
            .font(Tokens.Typography.earnedStat)
            .tracking(Tokens.Typography.earnedStatTracking)
            .foregroundStyle(Tokens.Color.text)
    }
}
