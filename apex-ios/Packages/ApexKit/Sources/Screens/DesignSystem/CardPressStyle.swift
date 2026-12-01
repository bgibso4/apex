import Core
import SwiftUI

#if DEBUG
    import ScreenModels
#endif

/// A card that opens something: it presses in the moment a finger lands on it and springs back. A tap is pressed
/// for too short a time to see, so the press shows for a least time (`Core.PressHold`), and what the tap does never
/// waits for it: the push starts while the card is still pressed in (Ben, 2026-11-30 and, on the phone in the lab,
/// 2026-12-01: design/README.md, "Decided on the phone").
/// Design: APEX README, Locked moments ("a pressed card scales to 98% and springs back"); motion-decisions m11
/// ("Press in to 98% + spring back", chosen over "Dim only"). The spring back is the snappy one: the demos' curve is
/// 300 ms with an overshoot.
struct CardPressStyle: ButtonStyle {
    fileprivate var look = Look.ships

    func makeBody(configuration: Configuration) -> some View {
        PressedCard(configuration: configuration, look: look)
    }
}

extension CardPressStyle {
    /// How the press is drawn. The device lab's Card press exhibit starts on what ships and tries others.
    fileprivate struct Look {
        /// Ben's picks on the phone (2026-12-01): the depth and the least time are tokens; snapping in, no dim and
        /// starting on touch are this style's own rule, as nothing else draws a press.
        static let ships = Self(
            depth: Tokens.Motion.Scale.cardPress,
            hold: Tokens.Motion.Duration.pressHold,
            snapsIn: true,
            dim: 1,
            startsOnTouch: true
        )

        var depth: CGFloat
        /// The least time the press shows, in seconds.
        var hold: TimeInterval
        /// The whole depth in the first frame, where the other way comes in with the snappy spring.
        var snapsIn: Bool
        /// How bright the pressed card is drawn, as a multiple.
        var dim: Double
        /// Shown when the finger lands (`FingerProbe`), where the other way waits for iOS to say the card is pressed:
        /// inside a scroll view, for a quick tap, only as the finger lifts.
        var startsOnTouch: Bool
    }
}

#if DEBUG
    extension CardPressStyle {
        /// The device lab's Card press exhibit, starting on what ships.
        static var shippedTrials: PressTrials {
            let ships = Look.ships
            return PressTrials(
                depth: ships.depth,
                hold: ships.hold,
                comesIn: ships.snapsIn ? .snaps : .spring,
                dim: ships.dim,
                starts: ships.startsOnTouch ? .whenFingerLands : .whenIOSSays
            )
        }

        /// The device lab's values in place of what ships (the Card press exhibit).
        init(trials: PressTrials) {
            look = Look(
                depth: trials.depth.tried,
                hold: trials.hold.tried,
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
        guard let remaining = press.remaining(at: .now, minimum: .seconds(look.hold)) else { return }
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
