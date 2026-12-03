import SwiftUI

/// The grey line under a frame's big thing: 14/400, line height 1.4.
struct ReviewLine: View {
    let text: String

    /// 1.4 × 14 − 14.
    private static let lineSpacing: CGFloat = 5.6

    var body: some View {
        Text(text)
            .font(Tokens.Typography.reviewLine)
            .lineSpacing(Self.lineSpacing)
            .foregroundStyle(Tokens.Color.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
