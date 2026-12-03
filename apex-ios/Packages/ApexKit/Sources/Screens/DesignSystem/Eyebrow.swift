import SwiftUI

/// An eyebrow or section label: uppercase, tracked, muted. Design: APEX README, Type.
struct Eyebrow: View {
    let text: String
    /// Muted, or the accent on a field being typed in (the Run demo's `fDistLab`).
    var color = Tokens.Color.textMuted
    /// The app's 11 pt, or the earned card's 9 pt stat label (13c, 15a).
    var size = Size.standard

    enum Size {
        case standard
        case earned
    }

    var body: some View {
        Text(text)
            .font(size == .earned ? Tokens.Typography.earnedLabel : Tokens.Typography.eyebrow)
            .tracking(size == .earned ? Tokens.Typography.earnedLabelTracking : Tokens.Typography.eyebrowTracking)
            .textCase(.uppercase)
            .foregroundStyle(color)
    }
}
