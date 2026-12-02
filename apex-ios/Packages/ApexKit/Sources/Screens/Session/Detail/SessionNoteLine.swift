import SwiftUI

/// A note as Session detail writes it: the lines icon in grey, then the text, wrapping (the demo's notes row, on
/// the Notes card, at an exercise card's foot, and inside Edit session's note fields).
/// Design: the demo's row (`gap:8px`; the 14 px icon `M4 6h16M4 12h16M4 18h10`, `text.alignleft`, 2 down, in
/// `#7C7E86`; the text 14 px, line-height 1.45). The demo's text is 14/400, which has no token: `field`, 14/500.
struct SessionNoteLine<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        HStack(alignment: .top, spacing: NoteLineMetric.gap) {
            Image(systemName: "text.alignleft")
                .foregroundStyle(Tokens.Color.textMuted)
                .padding(.top, NoteLineMetric.iconDown)
            content
                .lineSpacing(NoteLineMetric.lineSpacing)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(Tokens.Typography.field)
    }
}

extension SessionNoteLine where Content == Text {
    /// A note read: its text in the secondary grey.
    init(_ text: String) {
        content = Text(text).foregroundStyle(Tokens.Color.textSecondary)
    }
}

private enum NoteLineMetric {
    static let gap: CGFloat = 8
    static let iconDown: CGFloat = 2
    /// Line-height 1.45 at 14 px is 20.3, over the system's 16.7 for the font.
    static let lineSpacing: CGFloat = 3.6
}
