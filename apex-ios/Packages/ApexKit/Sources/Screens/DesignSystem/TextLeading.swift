import SwiftUI
import UIKit

/// The demo's CSS `line-height` as SwiftUI's `lineSpacing`. CSS sets a line `size × lineHeight` tall; SwiftUI draws
/// each line at the font's own height and adds `lineSpacing` between lines. So the spacing is the CSS line less the
/// font's own: 14 pt at 1.45 is 20.3, over SF's 16.7, so 3.6. A type token with a `line-height` reads this through its
/// generated `…LineSpacing` (design/tokens.json): no screen works the number by hand.
///
/// Below the font's own line (the creed's 1.15 on 26) the spacing is negative, and SwiftUI then draws the lines that
/// much closer.
enum TextLeading {
    static func spacing(lineHeight: CGFloat, size: CGFloat, weight: Font.Weight) -> CGFloat {
        size * lineHeight - UIFont.systemFont(ofSize: size, weight: uiWeight(weight)).lineHeight
    }

    private static func uiWeight(_ weight: Font.Weight) -> UIFont.Weight {
        switch weight {
        case .regular: .regular
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        case .heavy: .heavy
        default: .regular
        }
    }
}

extension View {
    /// The demo's whole CSS line box for a type token's `…LineSpacing`: the spacing between lines, and half of it
    /// above the first line and below the last, where CSS puts its half-leading. Below the font's own line (the
    /// review's 72 at `line-height:1`) the half above and below go negative and the box closes in on the glyphs, as
    /// the demo draws it. SwiftUI draws lines no closer than the font's own, so between lines a negative spacing
    /// counts as none: the creed's two lines are 31 apart where the demo's are 29.9. (`lineHeight(.exact)` gets
    /// 29.9, but sets the lines 1.5 lower in their box than CSS does.)
    func lineBox(_ spacing: CGFloat) -> some View {
        lineSpacing(spacing).padding(.vertical, spacing / 2)
    }
}
