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
        static let border: CGFloat = 1
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Tokens.Radius.card)
        RestDayText(card: card, hairline: Tokens.Color.borderQuiet)
            .padding(.vertical, Metric.paddingVertical)
            .padding(.horizontal, Tokens.Spacing.cardPaddingHorizontal)
            .background(Tokens.Color.cardBase, in: shape)
            .overlay { shape.strokeBorder(Tokens.Color.borderQuiet, lineWidth: Metric.border) }
    }
}
