import ScreenModels
import SwiftUI

/// A set row's number in the live card's load or value column: the row's colour, or, still to fill in
/// (`ExerciseCard.emptyCell`), a dim dash whatever the row's look (Ben, 2026-12-05: "A dash, as the mock", mock 4a).
struct SetCell: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(Tokens.Typography.recordValue)
            .foregroundStyle(text == ExerciseCard.emptyCell ? Tokens.Color.textMuted : color)
    }
}
