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

/// A Settings row's measurements: generic types cannot hold static ones.
private enum RowMetric {
    static let height: CGFloat = 52
    static let gap: CGFloat = 12
    /// The name's `padding:8px 0`.
    static let textPadding: CGFloat = 8
    static let hintGap: CGFloat = 2
}
