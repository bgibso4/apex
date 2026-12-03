import ScreenModels
import SwiftUI

/// The last frame: "That was Pillars", the creed as the headline and its second line in grey (2a). The demo's
/// measurements: each 10 under the one before; the creed 26/800 at line height 1.15, its line 15/400 at 1.45.
struct ReviewEnd: View {
    let eyebrow: String

    private static let gap: CGFloat = 10
    /// 1.15 × 26 − 26.
    private static let creedSpacing: CGFloat = 3.9
    /// 1.45 × 15 − 15.
    private static let lineSpacing: CGFloat = 6.75

    var body: some View {
        VStack(alignment: .leading, spacing: Self.gap) {
            ReviewEyebrow(text: eyebrow)
            Text(ProgramReview.creed)
                .font(Tokens.Typography.reviewCreed)
                .tracking(Tokens.Typography.reviewCreedTracking)
                .lineSpacing(Self.creedSpacing)
                .foregroundStyle(Tokens.Color.text)
            Text(ProgramReview.creedLine)
                .font(Tokens.Typography.reviewCreedLine)
                .lineSpacing(Self.lineSpacing)
                .foregroundStyle(Tokens.Color.textSecondary)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
