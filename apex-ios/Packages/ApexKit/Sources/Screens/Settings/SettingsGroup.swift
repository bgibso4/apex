import SwiftUI

/// A group of Settings rows: its label above, its card of rows parted by hairlines, its footer under it, as iOS
/// draws a grouped list (settings-decisions 1a). Design: the Settings demo (the label's `margin:14px 2px 8px`, the
/// page's `gap:8px`, the footer `12px` at `line-height:1.45` with `margin:8px 4px 0`).
struct SettingsGroup<Rows: View>: View {
    let label: String
    var footer: String?
    /// A line under the footer, in its style, that may hold a link (Notifications' line to iOS Settings).
    var notice: AttributedString?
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
            if let footer { Text(footer).groupFooter() }
            if let notice { Text(notice).groupFooter().tint(Tokens.Color.accent) }
        }
    }
}

extension Text {
    /// A line under a card, as iOS draws a grouped list's footer: a Settings group's, and the Backup page's status
    /// card's.
    func groupFooter() -> some View {
        self
            .font(Tokens.Typography.helper.weight(.regular))
            .lineSpacing(Tokens.Typography.helperLineSpacing)
            .foregroundStyle(Tokens.Color.textMuted)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, GroupMetric.footerSides)
            .padding(.top, GroupMetric.cardToFooter)
    }
}

/// A Settings group's measurements: generic types cannot hold static ones.
enum GroupMetric {
    /// Between one group's foot and the next label, on every page of groups: the label's `margin-top:14px` and the
    /// page's `gap:8px`.
    static let groupGap: CGFloat = 22
    /// The page's gap and the label's margin under it.
    fileprivate static let labelToCard: CGFloat = 16
    /// The page's gap and the footer's margin over it.
    fileprivate static let cardToFooter: CGFloat = 16
    fileprivate static let footerSides: CGFloat = 4
}
