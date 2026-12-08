import SwiftUI

/// An eyebrow or section label: uppercase, tracked, muted. Design: APEX README, Type.
struct Eyebrow: View {
    let text: String
    /// Muted, the accent on a field being typed in (the Run demo's `fDistLab`), or the faint grey of 15a's block names.
    var color = Tokens.Color.textMuted
    /// The app's 11 pt, the earned card's 9 pt stat label (13c, 15a), or 15a's block name under its pills.
    var size = Size.standard

    enum Size {
        case standard
        case earned
        case earnedBlockName
    }

    var body: some View {
        Text(text)
            .font(font)
            .tracking(tracking)
            .textCase(.uppercase)
            .foregroundStyle(color)
    }

    private var font: Font {
        switch size {
        case .standard: Tokens.Typography.eyebrow
        case .earned: Tokens.Typography.earnedLabel
        case .earnedBlockName: Tokens.Typography.earnedBlockName
        }
    }

    private var tracking: CGFloat {
        switch size {
        case .standard: Tokens.Typography.eyebrowTracking
        case .earned: Tokens.Typography.earnedLabelTracking
        case .earnedBlockName: Tokens.Typography.earnedBlockNameTracking
        }
    }
}
