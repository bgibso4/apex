import ScreenModels
import SwiftUI

/// The progression prompt under an exercise's RPE row: "Felt easy. Go to **170 lb**?" with ✓ and ✕, two round
/// tonal buttons; once answered, the line that replaced it ("↑ Next session · 170 lb") with Undo at its right.
/// Design: APEX README, "Workout session, progression prompt"; the live demo's prompt and result rows.
struct ProgressionPromptView: View {
    let line: ProgressionLine
    let answer: (Bool) -> Void
    let undo: () -> Void

    private enum Metric {
        /// The demo's prompt row: 8 above it (`margin-top:8px`), 8 under it (`padding-bottom:8px`), 8 between.
        static let promptAbove: CGFloat = 8
        static let promptBelow: CGFloat = 8
        static let gap: CGFloat = 8
        /// The demo's result row: 6 above it, at least 44 tall.
        static let resultAbove: CGFloat = 6
    }

    var body: some View {
        switch line {
        case .asking(let words, let amount, let isUp): asking(words, amount, isUp: isUp)
        case .answered(let words, let isMoss): answered(words, isMoss: isMoss)
        }
    }

    private func asking(_ words: String, _ amount: String, isUp: Bool) -> some View {
        let offered = Text(amount)
            .font(Tokens.Typography.promptStrong)
            .foregroundStyle(isUp ? Tokens.Color.moss : Tokens.Color.text)
        return HStack(spacing: Metric.gap) {
            Text("\(words) \(offered)?")
                .font(Tokens.Typography.meta)
                .foregroundStyle(Tokens.Color.textSecondary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            button("✓", color: Tokens.Color.text, id: "take") { answer(true) }
            button("✕", color: Tokens.Color.textSecondary, id: "keep") { answer(false) }
        }
        .padding(.top, Metric.promptAbove)
        .padding(.bottom, Metric.promptBelow)
    }

    private func button(_ glyph: String, color: Color, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(glyph)
                .font(Tokens.Typography.button)
                .foregroundStyle(color)
                .frame(width: Tokens.Size.promptButton, height: Tokens.Size.promptButton)
                .background(Tokens.Color.promptButton, in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("live.prompt.\(id)")
    }

    private func answered(_ words: String, isMoss: Bool) -> some View {
        HStack(spacing: Metric.gap) {
            Text(words)
                .font(Tokens.Typography.promptStrong)
                .foregroundStyle(isMoss ? Tokens.Color.moss : Tokens.Color.textSecondary)
            Spacer(minLength: 0)
            Button("Undo", action: undo)
                .buttonStyle(
                    DrawnButtonStyle { label in
                        label
                            .font(Tokens.Typography.footnote)
                            .foregroundStyle(Tokens.Color.textMuted)
                            .frame(minHeight: Tokens.Size.tapTarget)
                    })
        }
        .frame(minHeight: Tokens.Size.tapTarget)
        .padding(.top, Metric.resultAbove)
    }
}
