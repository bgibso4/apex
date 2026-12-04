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
    /// How the card fades in once the place has begun to open, and out as it closes: the overview demo's, unless
    /// given its own (Log a run's Pain after, motion u5).
    var fadeIn = Tokens.Motion.revealFadeIn.delay(Tokens.Motion.Duration.revealFadeDelay)
    var fadeOut = Tokens.Motion.revealFadeOut
    @ViewBuilder let card: (Item) -> Card

    /// The item last shown: what is drawn while the place closes, and what stays, unseen, once it has.
    @State private var last: Item?

    var body: some View {
        let isOpen = item != nil
        Reveal(shown: isOpen ? 1 : 0) {
            if let shown = item ?? last {
                card(shown)
                    .animation(
                        isOpen ? fadeIn.delay(openDelay) : fadeOut.delay(closeDelay)
                    ) { card in
                        card.opacity(isOpen ? 1 : 0)
                    }
                    .allowsHitTesting(isOpen)
            }
        }
        // Cut above and below only: what reaches past its sides (a scale's thumb at an end) is drawn whole.
        .clipShape(RowsClip())
        // The height's own timing. On this view alone: what is under it follows the height at every step without being
        // animated itself, so whatever else changes there with the item changes at once.
        .animation(isOpen ? opening.delay(openDelay) : closing.delay(closeDelay), value: isOpen)
        .onChange(of: item, initial: true) { _, item in
            if let item { last = item }
        }
    }
}

/// Its rect, and as much again to each side.
private nonisolated struct RowsClip: Shape {
    func path(in rect: CGRect) -> Path {
        Path(rect.insetBy(dx: -rect.width, dy: 0))
    }
}
