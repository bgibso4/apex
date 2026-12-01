import ScreenModels
import SwiftUI

/// Home's Today card on a rest day: calm, centred, with no button. The day, "Rest day", one line, and under a
/// hairline what comes next. Design: home-decisions turns 13b and 32b ("calm card, centered … tomorrow as
/// footnote"). The gaps are 32b's (design/export/Home Explorations.dc.html); the type is today's scale, which that
/// frame was drawn before. The surface is the app's card, where 32b draws a flat fill with a quieter border (Ben,
/// 2026-11-30: "it should be the same color as the other cards": design/README.md, "Decided by Ben").
struct RestDayCardView: View {
    let card: RestDayCard

    /// 32b pads the card 22 above and below its text, more than a card's own padding.
    private static let aboveAndBelowText: CGFloat = 22 - Tokens.Spacing.cardPaddingVertical

    var body: some View {
        Card {
            RestDayText(card: card)
                .padding(.vertical, Self.aboveAndBelowText)
        }
    }
}
