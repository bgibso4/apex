import SwiftUI

/// The grey line under a frame's big thing: 14/400, line height 1.4.
struct ReviewLine: View {
    let text: String

    var body: some View {
        Text(text)
            .font(Tokens.Typography.reviewLine)
            .lineBox(Tokens.Typography.reviewLineLineSpacing)
            .foregroundStyle(Tokens.Color.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
