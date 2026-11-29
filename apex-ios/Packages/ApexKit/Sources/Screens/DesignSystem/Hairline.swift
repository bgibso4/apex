import SwiftUI

/// A one-point line in the border colour: between the rows of a card, and between stats.
struct Hairline: View {
    private let axis: Axis
    private static let width: CGFloat = 1

    /// A line across by default; `.vertical` for one between columns, as tall as they are.
    init(_ axis: Axis = .horizontal) {
        self.axis = axis
    }

    var body: some View {
        Tokens.Color.border
            .frame(width: axis == .vertical ? Self.width : nil, height: axis == .horizontal ? Self.width : nil)
    }
}
