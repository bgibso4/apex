import SwiftUI

/// A lesser action that is the only button on its card, filled faintly: Do this today.
/// Design: APEX README, Actions ("Tonal: a lesser action with no other button on the card"; 44 pt, 14/600, no
/// border). The pressed opacity is the secondary's, the demos' `style-active`.
///
/// A capsule one is the Backup screens' (`docs/decisions/2026-12-08-backup-screens/page.html`, `.btn`:
/// `height:44px; border-radius:999px`, 14/600 on the tonal fill): Make a copy now, Undo restore, Restore this copy,
/// Start fresh (at the primary's height beside it).
struct TonalButtonStyle: ButtonStyle {
    var isCapsule = false
    /// Its height: the README's 44, or the primary's 50 beside a primary (Welcome back's Start fresh).
    var height = Tokens.Size.buttonTonal

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tokens.Typography.buttonSecondary)
            .foregroundStyle(Tokens.Color.text)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(
                Tokens.Color.tonalFill,
                in: RoundedRectangle(cornerRadius: isCapsule ? Tokens.Radius.pill : Tokens.Radius.card)
            )
            .contentShape(isCapsule ? AnyShape(.capsule) : AnyShape(.rect(cornerRadius: Tokens.Radius.card)))
            .opacity(configuration.isPressed ? SecondaryButtonStyle.pressedOpacity : 1)
            .animation(Tokens.Motion.quick, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == TonalButtonStyle {
    static var tonal: Self { Self() }
}
