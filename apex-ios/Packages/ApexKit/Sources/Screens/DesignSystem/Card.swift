import SwiftUI

/// A content card: painted light, never glass. Its 1 pt border is drawn outside its padding, as the demos' CSS
/// draws it, so a 14 × 16 card's content is 15 × 17 from its edge.
/// Design: APEX README, Color ("cards use the vertical gradient + lighter top edge") and Shape and spacing ("card
/// padding 14×16"). A card's demo may draw another padding; the demo wins (Ben, 2026-11-30, and his review of the
/// aligned build, 2026-12-01), so a card that differs gives its own (`EdgeInsets.card`).
struct Card<Content: View>: View {
    /// The padding inside the border: the README's 14 × 16 unless the card's demo draws another.
    var padding = EdgeInsets.card()
    @ViewBuilder let content: Content

    /// An instance constant: a generic type cannot hold a static one.
    private let borderWidth: CGFloat = 1

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Tokens.Radius.card)
        content
            .padding(padding)
            // CSS draws the border outside the padding; the strokes below are drawn inside the card's edge.
            .padding(borderWidth)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(
                    colors: [Tokens.Color.cardTop, Tokens.Color.cardBase], startPoint: .top, endPoint: .bottom),
                in: shape
            )
            .overlay { shape.strokeBorder(Tokens.Color.border, lineWidth: borderWidth) }
            .overlay {
                // The lighter top edge: it fades out down the corners, where the mock's border changes colour.
                shape.strokeBorder(Tokens.Color.borderTop, lineWidth: borderWidth)
                    .mask(alignment: .top) {
                        LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                            .frame(height: Tokens.Radius.card)
                    }
            }
    }
}

extension EdgeInsets {
    /// A card's padding: the README's 14 above and below and 16 at the sides, with whichever of them the card's
    /// demo draws otherwise.
    static func card(
        top: CGFloat = Tokens.Spacing.cardPaddingVertical,
        bottom: CGFloat = Tokens.Spacing.cardPaddingVertical,
        sides: CGFloat = Tokens.Spacing.cardPaddingHorizontal
    ) -> EdgeInsets {
        EdgeInsets(top: top, leading: sides, bottom: bottom, trailing: sides)
    }

    /// A card of rows that run from its top edge to its foot and bring their own height ("Lists group into cards").
    static let cardRows = card(top: 0, bottom: 0)
}
