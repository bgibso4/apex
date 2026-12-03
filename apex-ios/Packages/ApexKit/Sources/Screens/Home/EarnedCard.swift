import ScreenModels
import SwiftUI

/// Home's earned card: centred on `Card(isEarned:)`, the eyebrow in moss, a title, a line under it, then what the
/// card draws of its own and its stats in neutral ink, so they sit under the title and do not compete with the
/// recovery number. The eyebrow is 10 pt and the stats' labels 9 pt, as 13c and 15a draw them, smaller than the app's
/// 11 pt eyebrow (Ben, 2026-12-03: decisions page, card 4, the mock by default). No chevron and no button: Home makes the card a button when it opens something. Design: Home
/// Explorations 13c (the evening card, "lighter stats") and 15a (the celebration card), whose CSS the constants cite.
struct EarnedCard<Content: View>: View {
    /// How large the title is: a session's (13c) or a program's (15a).
    enum Title {
        case session
        case program

        var font: Font {
            switch self {
            case .session: Tokens.Typography.earnedTitle
            case .program: Tokens.Typography.celebrationTitle
            }
        }

        var tracking: CGFloat {
            switch self {
            case .session: Tokens.Typography.earnedTitleTracking
            case .program: Tokens.Typography.celebrationTitleTracking
            }
        }

        /// The title's `margin-top`: 8 in 13c, 10 in 15a.
        var gap: CGFloat {
            switch self {
            case .session: 8
            case .program: 10
            }
        }
    }

    let eyebrow: String
    let title: String
    var size = Title.session
    let line: String
    let stats: [SummaryStat]
    /// Between the line and the stats: the celebration card's bar. Nothing on the evening card.
    @ViewBuilder var content: Content

    var body: some View {
        Card(padding: EarnedCardMetric.card, kind: .earned) {
            VStack(spacing: 0) {
                Text(eyebrow)
                    .font(Tokens.Typography.earnedEyebrow)
                    .tracking(Tokens.Typography.earnedEyebrowTracking)
                    .textCase(.uppercase)
                    .foregroundStyle(Tokens.Color.moss)
                Text(title)
                    .font(size.font)
                    .tracking(size.tracking)
                    .foregroundStyle(Tokens.Color.text)
                    .multilineTextAlignment(.center)
                    .padding(.top, size.gap)
                Text(line)
                    .font(Tokens.Typography.value)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .padding(.top, EarnedCardMetric.titleToLine)
                // A stack, so an empty content takes no room and no gap.
                VStack(spacing: EarnedCardMetric.section) {
                    content
                    statRow
                }
                .padding(.top, EarnedCardMetric.section)
            }
            .frame(maxWidth: .infinity)
        }
    }

    /// Each stat a third of the card, a hairline between them.
    private var statRow: some View {
        HStack(spacing: 0) {
            ForEach(Array(stats.enumerated()), id: \.element.label) { index, stat in
                if index > 0 {
                    Rectangle()
                        .fill(Tokens.Color.border)
                        .frame(width: EarnedCardMetric.divider)
                }
                VStack(spacing: EarnedCardMetric.valueToLabel) {
                    value(of: stat)
                    Text(stat.label)
                        .font(Tokens.Typography.earnedLabel)
                        .tracking(Tokens.Typography.earnedLabelTracking)
                        .textCase(.uppercase)
                        .foregroundStyle(Tokens.Color.textMuted)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// "54 min", "95%", "6 wks": all at the stat's own size and ink, as 13c draws "54:12".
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

extension EarnedCard where Content == EmptyView {
    /// An earned card with nothing between its line and its stats.
    init(eyebrow: String, title: String, size: Title = .session, line: String, stats: [SummaryStat]) {
        self.init(eyebrow: eyebrow, title: title, size: size, line: line, stats: stats) { EmptyView() }
    }
}

/// `EarnedCard`'s measurements, outside it: a generic type holds no static stored property.
private enum EarnedCardMetric {
    /// `padding:20px 16px 16px`.
    static let card = EdgeInsets.card(top: 20, bottom: 16)
    /// `margin-top:4px` above the line.
    static let titleToLine: CGFloat = 4
    /// `margin-top:16px` above what follows the line, and above the stats.
    static let section: CGFloat = 16
    /// `gap:3px` between a stat's value and its label.
    static let valueToLabel: CGFloat = 3
    /// The 1 px `border-left` between stats.
    static let divider: CGFloat = 1
}
