import XCTest

extension XCUIElement {
    /// One end of a control, for `tap(near:)`.
    enum End {
        case leading, trailing
    }

    /// A tap 4 points inside one end of the element, at its middle height. XCUITest's own `tap()` lands at the
    /// centre, where a control whose touch area is only its label still takes it: Edit session's Add set took a tap
    /// on its label alone, its 40-point bar around the label dead, and no journey saw it (issue 378). The element's
    /// frame is what it draws once the drawing is the button's own (`DrawnButtonStyle`), so a tap near its end is
    /// a tap near the end of what the finger sees.
    func tap(near end: End) {
        let side: CGFloat = end == .leading ? 0 : 1
        let inset: CGFloat = end == .leading ? 4 : -4
        coordinate(withNormalizedOffset: CGVector(dx: side, dy: 0.5)).withOffset(CGVector(dx: inset, dy: 0)).tap()
    }
}
