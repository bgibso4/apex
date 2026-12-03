import SwiftUI

/// A group of Settings rows: its label above, its card of rows parted by hairlines, its footer under it, as iOS
/// draws a grouped list (settings-decisions 1a). Design: the Settings demo (the label's `margin:14px 2px 8px`, the
/// page's `gap:8px`, the footer `12px` at `line-height:1.45` with `margin:8px 4px 0`).
struct SettingsGroup<Rows: View>: View {
    let label: String
    var footer: String?
    @ViewBuilder let rows: Rows

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel(text: label)
                .padding(.bottom, GroupMetric.labelToCard)
            Card(padding: .cardRows) {
                Group(subviews: rows) { subviews in
                    VStack(spacing: 0) {
                        ForEach(Array(subviews.enumerated()), id: \.offset) { index, row in
                            if index > 0 { Hairline() }
                            row
                        }
                    }
                }
            }
            if let footer {
                Text(footer)
                    .font(Tokens.Typography.helper.weight(.regular))
                    .lineSpacing(GroupMetric.footerLeading)
                    .foregroundStyle(Tokens.Color.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, GroupMetric.footerSides)
                    .padding(.top, GroupMetric.cardToFooter)
            }
        }
    }
}

/// A Settings group's measurements: generic types cannot hold static ones.
private enum GroupMetric {
    /// The page's gap and the label's margin under it.
    static let labelToCard: CGFloat = 16
    /// The page's gap and the footer's margin over it.
    static let cardToFooter: CGFloat = 16
    static let footerSides: CGFloat = 4
    /// 12 pt at a line height of 1.45 is 17.4 pt, about 3 more than the font's own line.
    static let footerLeading: CGFloat = 3
}
