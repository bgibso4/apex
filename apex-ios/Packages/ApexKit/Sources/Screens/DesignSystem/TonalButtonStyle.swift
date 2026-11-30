import SwiftUI

/// A lesser action that is the only button on its card, filled faintly: Do this today.
/// Design: APEX README, Actions ("Tonal: a lesser action with no other button on the card"; 44 pt, 14/600, no
/// border). The pressed opacity is the secondary's, the demos' `style-active`.
struct TonalButtonStyle: ButtonStyle {
    private static let pressedOpacity = 0.6

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tokens.Typography.buttonSecondary)
            .foregroundStyle(Tokens.Color.text)
            .frame(maxWidth: .infinity, minHeight: Tokens.Size.buttonTonal)
            .background(Tokens.Color.tonalFill, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
            .opacity(configuration.isPressed ? Self.pressedOpacity : 1)
            .animation(Tokens.Motion.quick, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == TonalButtonStyle {
    static var tonal: Self { Self() }
}
