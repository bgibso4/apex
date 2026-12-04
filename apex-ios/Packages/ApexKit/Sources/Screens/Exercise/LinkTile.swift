import SwiftUI

/// A link's tile: the neutral one with the link mark, as nothing is fetched yet (NEEDS BEN: link previews). Resources'
/// rows and Edit link's sheet draw it.
/// Design: design/export/app/exercise.dc.html, Resources (the tile 84 × 52, radius 6, ringed; the mark 18).
struct LinkTile: View {
    private enum Metric {
        static let width: CGFloat = 84
        static let height: CGFloat = 52
        static let mark: CGFloat = 18
    }

    var body: some View {
        RoundedRectangle(cornerRadius: Tokens.Radius.nested)
            .fill(Tokens.Color.tonalFill)
            .strokeBorder(Tokens.Color.border)
            .frame(width: Metric.width, height: Metric.height)
            .overlay {
                Image(systemName: "link")
                    .font(Tokens.Typography.cardName)
                    .frame(width: Metric.mark, height: Metric.mark)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
    }
}
