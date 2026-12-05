import SwiftUI

/// A frame's eyebrow: moss, upper case, 12/700 with +1.2 tracking (c4a: the one exception to the 12 px rule). Grey
/// when `isQuiet`: a run ended early's "Ended in week 3" (h-story-ended-early).
struct ReviewEyebrow: View {
    let text: String
    var isQuiet = false

    var body: some View {
        Text(text.uppercased())
            .font(Tokens.Typography.reviewEyebrow)
            .tracking(Tokens.Typography.reviewEyebrowTracking)
            .foregroundStyle(isQuiet ? Tokens.Color.textSecondary : Tokens.Color.moss)
    }
}
