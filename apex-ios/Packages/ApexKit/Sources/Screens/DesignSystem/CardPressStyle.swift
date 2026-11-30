import SwiftUI

/// A card that opens something: it presses in while it is touched and springs back.
/// Design: APEX README, Locked moments ("a pressed card scales to 98% and springs back"); motion-decisions m11
/// ("Press in to 98% + spring back", chosen over "Dim only"). The spring is the snappy one: the demos' curve is
/// 300 ms with an overshoot.
struct CardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? Tokens.Motion.Scale.cardPress : 1)
            .animation(Tokens.Motion.snappy, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == CardPressStyle {
    static var cardPress: Self { Self() }
}
