import ScreenModels
import SwiftUI

/// Home's Today card on a rest day: calm, centred, flat, with no button. The day, "Rest day", one line, and under a
/// hairline what comes next. Design: home-decisions turns 13b and 32b ("calm card, centered … tomorrow as
/// footnote"; "no wash · flat"). The fill, the border and the gaps are 32b's (design/export/Home
/// Explorations.dc.html); the type is today's scale, which that frame was drawn before.
struct RestDayCardView: View {
    let card: RestDayCard

    private enum Metric {
        static let paddingVertical: CGFloat = 22
        static let eyebrowToTitle: CGFloat = 8
        static let titleToLine: CGFloat = 6
        static let lineToHairline: CGFloat = 16
        static let hairlineToNext: CGFloat = 12
        static let hairline: CGFloat = 1
        static let border: CGFloat = 1
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Tokens.Radius.card)
        VStack(spacing: 0) {
            Eyebrow(text: card.eyebrow)
            Text(card.title)
                .font(Tokens.Typography.readout)
                .tracking(Tokens.Typography.readoutTracking)
                .foregroundStyle(Tokens.Color.text)
                .padding(.top, Metric.eyebrowToTitle)
            Text(card.line)
                .font(Tokens.Typography.value)
                .foregroundStyle(Tokens.Color.textSecondary)
                .padding(.top, Metric.titleToLine)
            if let next = card.next {
                Tokens.Color.borderQuiet
                    .frame(height: Metric.hairline)
                    .padding(.top, Metric.lineToHairline)
                    .padding(.bottom, Metric.hairlineToNext)
                HStack(spacing: 0) {
                    Text("\(next.label) · ")
                        .foregroundStyle(Tokens.Color.textMuted)
                    Text(next.name)
                        .foregroundStyle(Tokens.Color.textSecondary)
                }
                .font(Tokens.Typography.helper)
                .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Metric.paddingVertical)
        .padding(.horizontal, Tokens.Spacing.cardPaddingHorizontal)
        .background(Tokens.Color.cardBase, in: shape)
        .overlay { shape.strokeBorder(Tokens.Color.borderQuiet, lineWidth: Metric.border) }
    }
}
