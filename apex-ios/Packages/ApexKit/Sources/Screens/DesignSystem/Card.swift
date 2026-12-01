import SwiftUI

/// A content card: painted light, never glass. Its 1 pt border is drawn outside its padding, as the demos' CSS
/// draws it, so a 14 × 16 card's content is 15 × 17 from its edge.
/// Design: APEX README, Color ("cards use the vertical gradient + lighter top edge") and Shape and spacing ("card
/// padding 14×16"). A card's demo may draw another padding; the demo wins (Ben, 2026-11-30, and his review of the
/// aligned build, 2026-12-01), so a card that differs gives its own (`EdgeInsets.card`).
///
/// An earned card (Workout complete's) has the README's moss wash at its top and a moss border, and no lighter top
/// edge: APEX README, Color ("Earned cards only: moss tint wash at the top, `radial-gradient(ellipse 80% 60% at 50%
/// 0%, rgba(108,163,131,0.13), transparent 70%)` over the card gradient, border moss at ~40%").
struct Card<Content: View>: View {
    /// The padding inside the border: the README's 14 × 16 unless the card's demo draws another.
    var padding = EdgeInsets.card()
    var isEarned = false
    @ViewBuilder let content: Content

    // Instance constants: a generic type cannot hold a static one.
    private let borderWidth: CGFloat = 1
    /// The wash's ellipse, in parts of the card (`ellipse 80% 60%`), and where its colour has faded (`70%`).
    private let washWidth = 0.8
    private let washHeight = 0.6
    private let washFade = 0.7

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Tokens.Radius.card)
        content
            .padding(padding)
            // CSS draws the border outside the padding; the strokes below are drawn inside the card's edge.
            .padding(borderWidth)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack {
                    LinearGradient(
                        colors: [Tokens.Color.cardTop, Tokens.Color.cardBase], startPoint: .top, endPoint: .bottom)
                    // Over the card's gradient, under its content.
                    if isEarned { wash }
                }
                .clipShape(shape)
            }
            .overlay {
                shape.strokeBorder(isEarned ? Tokens.Color.mossEdge : Tokens.Color.border, lineWidth: borderWidth)
            }
            .overlay {
                // The lighter top edge: it fades out down the corners, where the mock's border changes colour.
                if !isEarned {
                    shape.strokeBorder(Tokens.Color.borderTop, lineWidth: borderWidth)
                        .mask(alignment: .top) {
                            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                                .frame(height: Tokens.Radius.card)
                        }
                }
            }
    }

    /// The README's wash: an ellipse 80% of the card wide and 60% of it tall, centred on its top edge, moss at its
    /// centre and clear 70% of the way out.
    private var wash: some View {
        GeometryReader { proxy in
            let width = proxy.size.width * washWidth
            let height = proxy.size.height * washHeight
            RadialGradient(
                colors: [Tokens.Color.mossWash, Tokens.Color.mossWash.opacity(0)],
                center: .center,
                startRadius: 0,
                endRadius: width * washFade
            )
            // The gradient is drawn round and squashed to the ellipse.
            .frame(width: width * 2, height: width * 2)
            .scaleEffect(x: 1, y: height / width)
            .position(x: proxy.size.width / 2, y: 0)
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
