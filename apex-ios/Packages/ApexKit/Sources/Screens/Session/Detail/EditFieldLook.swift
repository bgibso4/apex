import SwiftUI

extension View {
    /// An edit field's look: tonal at rest; while typed in, the accent tint ringed in the accent (the demo's
    /// rgba(237,238,240,0.06), and the accent tint with a 1.5 ring while focused).
    func editFieldLook(isFocused: Bool) -> some View {
        background(
            isFocused ? Tokens.Color.accentTint : Tokens.Color.tonalFill,
            in: RoundedRectangle(cornerRadius: Tokens.Radius.card)
        )
        .overlay {
            if isFocused {
                RoundedRectangle(cornerRadius: Tokens.Radius.card)
                    .strokeBorder(Tokens.Color.accent, lineWidth: EditFieldRing.width)
            }
        }
    }
}

private enum EditFieldRing {
    static let width: CGFloat = 1.5
}
