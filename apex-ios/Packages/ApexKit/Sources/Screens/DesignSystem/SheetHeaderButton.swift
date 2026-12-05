import SwiftUI

extension View {
    /// A round button in a sheet's header, in the system's glass that answers the finger: the close button, and a
    /// sheet's own button at the top right (the exercise picker's Filter). Not for a menu: `SheetMenu` says why.
    func sheetGlassButton() -> some View {
        sheetHeaderIcon()
            .glassEffect(.regular.interactive(), in: .circle)
    }

    /// The icon of a round button in a sheet's header: the close button's, the ✓'s, a sheet's own button's and its
    /// •••'s. Its colour is the text's unless the button sets its own before it (the ✓'s, the Filter's).
    func sheetHeaderIcon() -> some View {
        labelStyle(.iconOnly)
            .font(Tokens.Typography.cardName)
            .foregroundStyle(Tokens.Color.text)
            .frame(width: Tokens.Size.tapTarget, height: Tokens.Size.tapTarget)
    }
}
