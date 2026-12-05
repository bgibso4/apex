import SwiftUI

/// A capsule that floats over what it acts on: the exercise picker's Do it next (blue) and Add to end (glass), and
/// its single Add. The README: "Two equal 50px capsules then float over the list, Do it next (blue) and Add to end
/// (glass)"; the live demo's `aHasSel` pair (design/export/app/live.dc.html: `height:50px; border-radius:999px`, the
/// blue one 15/700 on the accent, the glass one 15/600 in the text's colour). The glass is the system's that answers
/// the finger, as every floating glass control of the app (the keyboard bar, All exercises' +); the demo's
/// `box-shadow`s fall to "No shadows". Drawn inside the style, so the whole capsule takes the tap (issue 378).
struct CapsuleButtonStyle: ButtonStyle {
    enum Fill {
        case accent, glass
    }

    let fill: Fill

    func makeBody(configuration: Configuration) -> some View {
        switch fill {
        case .accent:
            label(configuration, font: Tokens.Typography.button, colour: Tokens.Color.onAccent)
                .background(Tokens.Color.accent, in: .capsule)
                .contentShape(.capsule)
                .opacity(configuration.isPressed ? SecondaryButtonStyle.pressedOpacity : 1)
                .animation(Tokens.Motion.quick, value: configuration.isPressed)
        case .glass:
            // The interactive glass shows the press itself. Tinted with the demo's fill (`rgba(52,56,65,0.78)`): the
            // plain glass let a row's words under it read through, sharp.
            label(configuration, font: Tokens.Typography.lead, colour: Tokens.Color.text)
                .contentShape(.capsule)
                .glassEffect(.regular.tint(Tokens.Color.floatingGlass).interactive(), in: .capsule)
        }
    }

    private func label(_ configuration: Configuration, font: Font, colour: Color) -> some View {
        configuration.label
            .font(font)
            .foregroundStyle(colour)
            .frame(maxWidth: .infinity, minHeight: Tokens.Size.buttonPrimary)
    }
}
