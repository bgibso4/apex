import SwiftUI

/// A small accent pill beside a label: where something stands now ("Week 3 of 11"). A quiet one is grey: what
/// happened to a session, beside its name (History's and Calendar's "Moved": APEX README, "Week circles"; the
/// History demo draws it white at 8% under grey text).
/// Design: APEX README, Programs (the active program "carries a 'Week 3 of 11' tag"); tints are 10% of the hue
/// (Color). The height and padding are the Library demo's (design/export/app/library.dc.html).
struct Tag: View {
    let text: String
    var isQuiet = false

    private enum Metric {
        static let height: CGFloat = 20
        static let sidePadding: CGFloat = 8
    }

    var body: some View {
        Text(text)
            .font(Tokens.Typography.eyebrow)
            .foregroundStyle(isQuiet ? Tokens.Color.textSecondary : Tokens.Color.accent)
            .lineLimit(1)
            .padding(.horizontal, Metric.sidePadding)
            .frame(height: Metric.height)
            .background(isQuiet ? Tokens.Color.tagFill : Tokens.Color.accentTint, in: Capsule())
            .fixedSize()
    }
}
