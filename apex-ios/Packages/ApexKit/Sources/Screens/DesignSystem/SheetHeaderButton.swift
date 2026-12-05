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
        barMark()
            .foregroundStyle(Tokens.Color.text)
            .frame(width: Tokens.Size.tapTarget, height: Tokens.Size.tapTarget)
    }

    /// The ✕ and ✓ of a header, at one size wherever they are: a sheet's (above) and an edit view's bar (Edit sets,
    /// Edit session; mock D, `docs/decisions/2026-12-03-add-set/img/d-editing.jpg`, draws them as the sheets'). The
    /// system's bar would draw them larger and thinner.
    func barMark() -> some View {
        labelStyle(.iconOnly)
            .font(Tokens.Typography.cardName)
    }
}
