import ScreenModels
import SwiftUI

/// A frame's rows: the name filling the line, a grey detail, the value at the right at least 44 wide, on one
/// baseline, 11 above and below, a hairline above every row but the first (the demo's rows). The rows "and N more"
/// opened come after, fading in once the list has started to grow (r4).
struct ReviewRows: View {
    let rows: [ProgramReview.Row]
    let more: [ProgramReview.Row]

    private static let vertical: CGFloat = 11
    private static let gap: CGFloat = 10
    private static let valueWidth: CGFloat = 44
    private static let hairline: CGFloat = 1

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array((rows + more).enumerated()), id: \.element.id) { index, row in
                self.row(row, index: index)
                    .transition(
                        .opacity.animation(
                            Tokens.Motion.reviewMoreRows.delay(Tokens.Motion.Duration.reviewMoreRowsDelay)))
            }
        }
    }

    private func row(_ row: ProgramReview.Row, index: Int) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Self.gap) {
            Text(row.name)
                .font(Tokens.Typography.lead)
                .foregroundStyle(Tokens.Color.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(row.detail)
                .font(Tokens.Typography.note)
                .foregroundStyle(Tokens.Color.textSecondary)
            Text(row.value)
                .font(Tokens.Typography.recordValue)
                .foregroundStyle(ink(row.ink))
                .frame(minWidth: Self.valueWidth, alignment: .trailing)
        }
        .lineLimit(1)
        .padding(.vertical, Self.vertical)
        .overlay(alignment: .top) {
            if index > 0 {
                Tokens.Color.border.frame(height: Self.hairline)
            }
        }
    }

    private func ink(_ ink: ProgramReview.Ink) -> Color {
        switch ink {
        case .text: Tokens.Color.text
        case .moss: Tokens.Color.moss
        case .grey: Tokens.Color.textSecondary
        }
    }
}
