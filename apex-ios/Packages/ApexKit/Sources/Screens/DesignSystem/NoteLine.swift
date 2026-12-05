import SwiftUI

/// A note as Session detail writes it: the lines icon in grey, then the text, wrapping (the demo's notes row, on
/// the Notes card, at an exercise card's foot, inside Edit session's note fields, and in Edit exercise's filled
/// Note).
/// Design: the demo's row (`gap:8px`; the 14 px icon `M4 6h16M4 12h16M4 18h10`, `text.alignleft`, 2 down, in
/// `#7C7E86`; the text 14 px, line-height 1.45). The demo's text is 14/400, which has no token: `field`, 14/500.
/// Without its icon (`showsIcon` false: an exercise's Note while empty, Log a run's always) it is the content alone,
/// in its own font.
struct NoteLine<Content: View>: View {
    var showsIcon = true
    let content: Content

    init(showsIcon: Bool = true, @ViewBuilder content: () -> Content) {
        self.showsIcon = showsIcon
        self.content = content()
    }

    var body: some View {
        // The content stays one view whether or not the icon shows, so a field in it keeps its focus.
        HStack(alignment: .top, spacing: NoteLineMetric.gap) {
            if showsIcon {
                Image(systemName: "text.alignleft")
                    .foregroundStyle(Tokens.Color.textMuted)
                    .padding(.top, NoteLineMetric.iconDown)
            }
            content
                .lineSpacing(showsIcon ? NoteLineMetric.lineSpacing : 0)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(Tokens.Typography.field)
    }
}

extension NoteLine where Content == Text {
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
