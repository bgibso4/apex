import Core
import SwiftUI

/// A card that opens something: it presses in when it is touched and springs back. A tap is pressed for too short
/// a time to see, so the press shows for a least time (`Core.PressHold`), and what the tap does never waits for it:
/// the push starts while the card is still pressed in (Ben, 2026-11-30: design/README.md, "Decided on the phone").
/// Design: APEX README, Locked moments ("a pressed card scales to 98% and springs back"); motion-decisions m11
/// ("Press in to 98% + spring back", chosen over "Dim only"). The spring is the snappy one: the demos' curve is
/// 300 ms with an overshoot.
struct CardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PressedCard(configuration: configuration)
    }
}

/// The style's body is a view of its own, to hold since when the press has shown.
private struct PressedCard: View {
    let configuration: ButtonStyleConfiguration

    /// When the press began to show; none while the card is at rest.
    @State private var shownSince: ContinuousClock.Instant?
    /// The wait before a lifted press lets go. Not the view's own task: that one stops when the screen under the
    /// push goes out of sight, and the card would stay pressed in.
    @State private var lettingGo: Task<Void, Never>?

    var body: some View {
        configuration.label
            .scaleEffect(shownSince == nil ? 1 : Tokens.Motion.Scale.cardPress)
            .animation(Tokens.Motion.snappy, value: shownSince == nil)
            .onChange(of: configuration.isPressed) { _, isPressed in
                lettingGo?.cancel()
                if isPressed {
                    shownSince = .now
                } else if let shownSince {
                    letGo(
                        after: PressHold.remaining(
                            pressedFor: .now - shownSince, minimum: .seconds(Tokens.Motion.Duration.pressHold)))
                }
            }
    }

    private func letGo(after remaining: Duration) {
        lettingGo = Task {
            // try?: the wait only fails when it is cancelled, by a new press, and that press decides what shows.
            // Asked again after the wait, for a press that came as the wait ended.
            try? await Task.sleep(for: remaining)
            if !Task.isCancelled { shownSince = nil }
        }
    }
}

extension ButtonStyle where Self == CardPressStyle {
    static var cardPress: Self { Self() }
}
