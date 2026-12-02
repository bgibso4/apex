import SwiftUI

/// The place of a card that comes and goes at the top of a page. While there is an `item` its card is shown; when
/// one arrives the place grows open from no height, pushing what is under it down, and the card fades in once it
/// has begun to; when it goes, the card fades and the place closes.
/// Design: APEX README, Program screens motion ("the paused card grows open at the top (350ms smooth, content
/// fading in after), and Resume fades it then closes it"); motion-decisions turn 5, p2. The fade's lengths and its
/// wait are the overview demo's (`opacity .3s ease .12s` to open, `.2s ease` to close).
///
/// Not a transition: one that was tried grew open and then went in no time when its view was removed. Here the
/// card of the item last shown stays, at no height and clear, so it is there to be drawn while the place closes.
struct GrowsOpen<Item: Equatable, Card: View>: View {
    let item: Item?
    /// How its height opens and closes: the README's 350 ms smooth for the overview's paused card; Home's check-in's
    /// own (motion-decisions, Home: 440 ms to open, 320 ms to collapse).
    var opening = Tokens.Motion.smooth
    var closing = Tokens.Motion.smooth
    /// How long it waits before it opens, and before it closes: Home's check-in arrives after the cards have risen,
    /// and closes once its sheet has gone (the Home demo's motion).
    var openDelay: TimeInterval = 0
    var closeDelay: TimeInterval = 0
    @ViewBuilder let card: (Item) -> Card

    /// The item last shown: what is drawn while the place closes, and what stays, unseen, once it has.
    @State private var last: Item?

    var body: some View {
        let isOpen = item != nil
        Reveal(shown: isOpen ? 1 : 0) {
            if let shown = item ?? last {
                card(shown)
                    .animation(
                        isOpen ? fadeIn.delay(openDelay) : Tokens.Motion.revealFadeOut.delay(closeDelay)
                    ) { card in
                        card.opacity(isOpen ? 1 : 0)
                    }
                    .allowsHitTesting(isOpen)
            }
        }
        .clipped()
        // The height's own timing. On this view alone: what is under it follows the height at every step without being
        // animated itself, so whatever else changes there with the item changes at once.
        .animation(isOpen ? opening.delay(openDelay) : closing.delay(closeDelay), value: isOpen)
        .onChange(of: item, initial: true) { _, item in
            if let item { last = item }
        }
    }

    /// An instance constant: a generic type cannot hold a static one.
    private let fadeIn = Tokens.Motion.revealFadeIn.delay(Tokens.Motion.Duration.revealFadeDelay)
}

/// Gives its one view all of its own height when `shown` is 1 and none at 0, from the top down. A layout, because
/// a layout's own number is what the page is laid out again from at every step of an animation.
private nonisolated struct Reveal: Layout {
    var shown: CGFloat

    var animatableData: CGFloat {
        get { shown }
        set { shown = newValue }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let size = subviews.first?.sizeThatFits(proposal) else { return .zero }
        return CGSize(width: size.width, height: size.height * shown)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(
            at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(width: bounds.width, height: nil))
    }
}
