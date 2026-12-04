import ScreenModels
import SwiftUI

/// A run in words, its kind in white and the rest grey: "Run · 3.1 mi · 28 min" (Calendar Demo `:66`, `:71`; History
/// Demo `:65`). The font is the screen's: Calendar's card line, History's row line.
struct CardioLineText: View {
    let line: CardioLine

    var body: some View {
        Text("\(Text(line.kind).foregroundStyle(Tokens.Color.text)) · \(line.detail)")
            .foregroundStyle(Tokens.Color.textSecondary)
    }
}
