import SwiftUI

/// A row of a program's Progression: a name over one line, and something at its right. The line is in the accent
/// where it says the run is there now (the block it is in). The measurements are the preview demo's
/// (design/export/app/preview.dc.html).
struct ProgressionRow<Trailing: View>: View {
    let title: String
    let line: String
    var isLineAccented = false
    @ViewBuilder let trailing: Trailing

    /// Instance constants: a generic type cannot hold static ones.
    private let minHeight: CGFloat = 56
    private let titleToLine: CGFloat = 2
    private let textToTrailing: CGFloat = 10

    var body: some View {
        HStack(spacing: textToTrailing) {
            VStack(alignment: .leading, spacing: titleToLine) {
                Text(title)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.text)
                Text(line)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(isLineAccented ? Tokens.Color.accent : Tokens.Color.textMuted)
                    .monospacedDigit()
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            trailing
        }
        .frame(minHeight: minHeight)
        .contentShape(.rect)
    }
}
