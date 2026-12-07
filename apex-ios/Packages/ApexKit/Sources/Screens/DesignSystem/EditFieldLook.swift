import SwiftUI

/// What an edit field fills with while typed in. The demos differ by screen: Edit session's fields, Log a run's note
/// and Set est. 1RM's box take the accent tint (session.dc.html `rgba(101,155,200,0.12)`, run.dc.html `0.10`,
/// design/mocks/exercise.setMax.png); New and Edit exercise's fields and the workout's note keep the tonal fill
/// (exercises.dc.html, exercise.dc.html, live.dc.html: `rgba(237,238,240,0.06)` with the ring alone).
enum EditFieldFocusFill {
    case accentTint
    case tonal
}

extension View {
    /// An edit field's look: tonal at rest; while typed in, ringed in the accent (the demos' 1.5 ring) over its
    /// focused fill.
    func editFieldLook(isFocused: Bool, focusFill: EditFieldFocusFill) -> some View {
        background(
            isFocused && focusFill == .accentTint ? Tokens.Color.accentTint : Tokens.Color.tonalFill,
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
