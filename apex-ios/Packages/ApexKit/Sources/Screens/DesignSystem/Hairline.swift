import SwiftUI

/// A one-point line in the border colour: between the rows of a card, and between stats. Session detail's set rows
/// take the demo's row line, a shade under it (Ben, 2026-12-03: decisions page, card 14).
struct Hairline: View {
    private let axis: Axis
    private let color: Color
    private static let width: CGFloat = 1

    /// A line across by default; `.vertical` for one between columns, as tall as they are.
    init(_ axis: Axis = .horizontal, color: Color = Tokens.Color.border) {
        self.axis = axis
        self.color = color
    }

    var body: some View {
        color
            .frame(width: axis == .vertical ? Self.width : nil, height: axis == .horizontal ? Self.width : nil)
    }
}
