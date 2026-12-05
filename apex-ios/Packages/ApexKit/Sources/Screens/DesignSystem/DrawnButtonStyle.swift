import SwiftUI

/// A button that takes a tap on the whole of what it draws (issue 378). What is drawn by modifiers on a button,
/// after it (a fill, a frame, an outline, a content shape), is not the button: Edit session's Add set took a tap on
/// its label alone, its 40-point bar around the label dead, and the live card's Detail · Swap · Note missed taps
/// near their ends. Drawn here, the look is the label's own, so the touch area is the whole drawing, its bounds as
/// its content shape, by construction. Every button whose look is not one of the named styles (primary, secondary,
/// tonal, end, card press) draws it here: `ButtonsDrawInsideTests` fails on a button made larger from outside and
/// then drawn, or given a content shape, there.
/// Pressed, it reads as a text action does: the secondary's opacity (the demos' `style-active`). It draws nothing
/// of its own for a disabled button: one that can be disabled keeps `.plain`, which dims it, with its look inside
/// its label and a content shape there (Progress's arrows, the keyboard bar's ↑ ↓).
struct DrawnButtonStyle<Drawn: View>: ButtonStyle {
    private let draw: @MainActor (ButtonStyleConfiguration.Label) -> Drawn

    init(_ draw: @escaping @MainActor (ButtonStyleConfiguration.Label) -> Drawn) {
        self.draw = draw
    }

    func makeBody(configuration: Configuration) -> some View {
        draw(configuration.label)
            .contentShape(.rect)
            .opacity(configuration.isPressed ? SecondaryButtonStyle.pressedOpacity : 1)
            .animation(Tokens.Motion.quick, value: configuration.isPressed)
    }
}
