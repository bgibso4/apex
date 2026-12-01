import Core
import SwiftUI

#if DEBUG
    import ScreenModels
#endif

/// A card that opens something: it presses in when it is touched and springs back. A tap is pressed for too short
/// a time to see, so the press shows for a least time (`Core.PressHold`), and what the tap does never waits for it:
/// the push starts while the card is still pressed in (Ben, 2026-11-30: design/README.md, "Decided on the phone").
/// Design: APEX README, Locked moments ("a pressed card scales to 98% and springs back"); motion-decisions m11
/// ("Press in to 98% + spring back", chosen over "Dim only"). The spring is the snappy one: the demos' curve is
/// 300 ms with an overshoot.
struct CardPressStyle: ButtonStyle {
    fileprivate var look = Look.tokens

    func makeBody(configuration: Configuration) -> some View {
        PressedCard(configuration: configuration, look: look)
    }
}

extension CardPressStyle {
    /// How the press is drawn. The app's is the tokens'; the device lab's Card press exhibit tries others.
    fileprivate struct Look {
        static let tokens = Self(
            depth: Tokens.Motion.Scale.cardPress,
            hold: .seconds(Tokens.Motion.Duration.pressHold),
            snapsIn: false,
            dim: 1,
            startsOnTouch: false
        )

        var depth: CGFloat
        var hold: Duration
        /// The whole depth in the first frame, where the tokens' comes in with the snappy spring.
        var snapsIn: Bool
        /// How bright the pressed card is drawn, as a multiple.
        var dim: Double
        /// Shown when the finger lands, where the tokens' waits for iOS to say the card is pressed.
        var startsOnTouch: Bool
    }
}

#if DEBUG
    extension CardPressStyle {
        /// The device lab's values in place of the tokens' (the Card press exhibit).
        init(trials: PressTrials) {
            look = Look(
                depth: trials.depth.tried,
                hold: .seconds(trials.hold.tried),
                snapsIn: trials.comesIn.tried == .snaps,
                dim: trials.dim.tried,
                startsOnTouch: trials.starts.tried == .whenFingerLands
            )
        }
    }
#endif

/// The style's body is a view of its own, to hold since when the press has shown.
private struct PressedCard: View {
    let configuration: ButtonStyleConfiguration
    let look: CardPressStyle.Look

    @State private var press = PressShowing()
    /// The wait before a lifted press lets go. Not the view's own task: that one stops when the screen under the
    /// push goes out of sight, and the card would stay pressed in.
    @State private var lettingGo: Task<Void, Never>?

    var body: some View {
        card
            .onChange(of: configuration.isPressed) { _, isPressed in
                change { $0.system(pressed: isPressed, at: .now) }
            }
    }

    @ViewBuilder private var card: some View {
        let drawn = configuration.label
            .scaleEffect(press.isShown ? look.depth : 1)
            .colorMultiply(Color(white: press.isShown ? look.dim : 1))
            // A press that snaps in takes no animation on the way in; the way back is always the spring.
            .transaction(value: press.isShown) { transaction in
                if look.snapsIn, press.isShown { transaction.animation = nil }
            }
            .animation(Tokens.Motion.snappy, value: press.isShown)
        if look.startsOnTouch {
            drawn.gesture(
                FingerProbe(
                    landed: { change { $0.fingerLanded(at: .now) } },
                    lifted: { change { $0.fingerLifted() } },
                    left: { change { $0.fingerLeft() } }))
        } else {
            drawn
        }
    }

    /// Applies what happened, then waits out what is left of the least time, if the press is no longer held.
    private func change(_ event: (inout PressShowing) -> Void) {
        lettingGo?.cancel()
        event(&press)
        guard let remaining = press.remaining(at: .now, minimum: look.hold) else { return }
        lettingGo = Task {
            // try?: the wait only fails when it is cancelled, by a new event, and that event decides what shows.
            // Asked again after the wait, for an event that came as the wait ended.
            try? await Task.sleep(for: remaining)
            if !Task.isCancelled { press.letGo() }
        }
    }
}

extension ButtonStyle where Self == CardPressStyle {
    static var cardPress: Self { Self() }
}
