import ScreenModels
import SwiftUI

/// A finished workout's top card: the program line, the session's name, the clock and its time range, then Time ·
/// PRs · Sets · Avg RPE centred in quarters. Session detail draws it plain; Workout complete draws it as the
/// earned card (APEX README, "Workout complete": "Session detail's top card ... drawn as the earned card").
/// Design: session-decisions, Locked ("Top card", 3a's clock line, 4b's time, 5a's order); the Session Detail
/// Demo's and the live demo's card, whose measurements these are.
struct SessionHeadingCard: View {
    let heading: WorkoutComplete
    var isEarned = false

    private enum Metric {
        /// 16 all round (`padding:16px`).
        static let card = EdgeInsets.card(top: 16, bottom: 16)
        static let eyebrowToTitle: CGFloat = 4
        static let titleToWhen: CGFloat = 6
        static let clockToWhen: CGFloat = 6
        /// The hairline over the stats, 14 under the line and 14 over the stats.
        static let whenToStats: CGFloat = 14
        static let valueToLabel: CGFloat = 4
    }

    var body: some View {
        Card(padding: Metric.card, kind: isEarned ? .earned : .plain) {
            VStack(alignment: .leading, spacing: 0) {
                Eyebrow(text: heading.eyebrow)
                Text(heading.title)
                    .font(Tokens.Typography.cardTitle)
                    .tracking(Tokens.Typography.cardTitleTracking)
                    .foregroundStyle(Tokens.Color.text)
                    .padding(.top, Metric.eyebrowToTitle)
                HStack(spacing: Metric.clockToWhen) {
                    // The demo's 13 px clock, the line's own size.
                    Image(systemName: "clock")
                    Text(heading.when)
                }
                .font(Tokens.Typography.meta)
                .foregroundStyle(Tokens.Color.textSecondary)
                .padding(.top, Metric.titleToWhen)
                Hairline()
                    .padding(.vertical, Metric.whenToStats)
                HStack(spacing: 0) {
                    ForEach(heading.stats, id: \.label) { stat in
                        VStack(spacing: Metric.valueToLabel) {
                            value(of: stat)
                            Eyebrow(text: stat.label)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    /// The numbers large, the units small and grey: "1 h 23 m", "21 / 21".
    private func value(of stat: SummaryStat) -> Text {
        stat.parts.reduce(Text(verbatim: "")) { text, part in
            let next =
                switch part {
                case .number(let number):
                    Text(number).font(Tokens.Typography.statValue).foregroundStyle(Tokens.Color.text)
                case .unit(let unit):
                    Text(unit).font(Tokens.Typography.metricLabel).foregroundStyle(Tokens.Color.textSecondary)
                }
            return Text("\(text)\(next)")
        }
    }
}
