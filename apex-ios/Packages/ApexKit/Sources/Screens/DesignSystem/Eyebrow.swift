import SwiftUI

/// An eyebrow or section label: uppercase, tracked, muted. Design: APEX README, Type.
struct Eyebrow: View {
    let text: String
    /// Muted, or the accent on a field being typed in (the Run demo's `fDistLab`).
    var color = Tokens.Color.textMuted

    var body: some View {
        Text(text)
            .font(Tokens.Typography.eyebrow)
            .tracking(Tokens.Typography.eyebrowTracking)
            .textCase(.uppercase)
            .foregroundStyle(color)
    }
}
