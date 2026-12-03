import SwiftUI

/// A frame's eyebrow: moss, upper case, 12/700 with +1.2 tracking (c4a: the one exception to the 12 px rule).
struct ReviewEyebrow: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(Tokens.Typography.reviewEyebrow)
            .tracking(Tokens.Typography.reviewEyebrowTracking)
            .foregroundStyle(Tokens.Color.moss)
    }
}
