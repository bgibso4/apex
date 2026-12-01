import SwiftUI

/// A button that changes state in place and keeps its size: the live workout's Continue and Finish workout, quiet,
/// then blue, then moss. Only the fill and the text's colour change (APEX README, Actions: "same height, corners
/// and type in every state"; "end buttons").
struct EndButtonStyle: ButtonStyle {
    enum Fill {
        case tonal, accent, moss
    }

    let fill: Fill

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tokens.Typography.button)
            .foregroundStyle(fill == .tonal ? Tokens.Color.text : Tokens.Color.onAccent)
            .frame(maxWidth: .infinity, minHeight: Tokens.Size.buttonPrimary)
            .background(background, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
            .opacity(configuration.isPressed ? SecondaryButtonStyle.pressedOpacity : 1)
            .animation(Tokens.Motion.quick, value: fill)
            .animation(Tokens.Motion.quick, value: configuration.isPressed)
    }

    private var background: Color {
        switch fill {
        case .tonal: Tokens.Color.tonalFill
        case .accent: Tokens.Color.accent
        case .moss: Tokens.Color.moss
        }
    }
}
