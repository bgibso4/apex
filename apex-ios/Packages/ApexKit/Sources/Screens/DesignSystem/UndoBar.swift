import SwiftUI

/// What a removal says while it can be undone (exercise-detail-notes, "Resources": "Remove shows an Undo toast"): a
/// capsule at the foot of the page, the line and Undo, gone by itself after a while. No demo draws it: the plainest
/// (NEEDS BEN).
struct UndoBar: View {
    let text: String
    let undo: () -> Void
    /// Called when it goes by itself.
    let gone: () -> Void

    private enum Metric {
        static let height: CGFloat = 44
        static let inset: CGFloat = 16
        static let gap: CGFloat = 12
        static let bottom: CGFloat = 12
        /// How long Undo is offered: a default (NEEDS BEN).
        static let shown = Duration.seconds(5)
    }

    var body: some View {
        HStack(spacing: Metric.gap) {
            Text(text)
                .font(Tokens.Typography.field)
                .foregroundStyle(Tokens.Color.text)
                .lineLimit(1)
            Button("Undo", action: undo)
                .font(Tokens.Typography.cardName)
                .foregroundStyle(Tokens.Color.accent)
        }
        .padding(.horizontal, Metric.inset)
        .frame(height: Metric.height)
        .glassEffect(.regular, in: .capsule)
        .padding(.bottom, Metric.bottom)
        .task {
            // A sleep cut short is the bar gone already (the page left, or Undo): nothing to forget then.
            try? await Task.sleep(for: Metric.shown)
            if !Task.isCancelled { gone() }
        }
    }
}
