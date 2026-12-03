import SwiftUI

/// One row of a Settings card: its name (with a hint under it, where the row has one) at the left, its control at
/// the right. Design: the Settings demo (design/export/app/settings.dc.html: `min-height:52px`, `gap:12px`, the name
/// `15px`, the hint `12px` with `margin-top:2px`).
struct SettingsRow<Control: View>: View {
    let name: String
    var hint: String?
    @ViewBuilder let control: Control

    var body: some View {
        HStack(spacing: RowMetric.gap) {
            VStack(alignment: .leading, spacing: RowMetric.hintGap) {
                Text(name)
                    .font(Tokens.Typography.lead.weight(.regular))
                    .foregroundStyle(Tokens.Color.text)
                if let hint {
                    Text(hint)
                        .font(Tokens.Typography.helper.weight(.regular))
                        .foregroundStyle(Tokens.Color.textSecondary)
                }
            }
            .padding(.vertical, RowMetric.textPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            control
        }
        .frame(minHeight: RowMetric.height)
    }
}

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

/// A Settings row's measurements: generic types cannot hold static ones.
private enum RowMetric {
    static let height: CGFloat = 52
    static let gap: CGFloat = 12
    static let textPadding: CGFloat = 8
    static let hintGap: CGFloat = 2
}

/// A Settings group's measurements.
private enum GroupMetric {
    /// The page's gap and the label's margin under it.
    static let labelToCard: CGFloat = 16
    /// The page's gap and the footer's margin over it.
    static let cardToFooter: CGFloat = 16
    static let footerSides: CGFloat = 4
    /// 12 pt at a line height of 1.45 is 17.4 pt, about 3 more than the font's own line.
    static let footerLeading: CGFloat = 3
}
