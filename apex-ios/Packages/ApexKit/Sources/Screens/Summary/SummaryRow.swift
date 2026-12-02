import SwiftUI

/// A row of a Program summary card: its name at the left, what it says, and a column at its right when the section
/// has one (a lift's change, a record's day). Rows are 44 tall at least with a hairline between them. The measurements
/// are the demo's (design/export/app/summary.dc.html: `min-height:44px;gap:10px`, the right column `width:40px`, a
/// day's `width:48px` in 12/500).
struct SummaryRow<Value: View>: View {
    let name: String
    /// What the right column says, in its colour. Nil for a section with no such column.
    var trailing: (text: String, color: Color)?
    /// The right column is a day: wider, and in the smaller type.
    var trailingIsDay = false
    @ViewBuilder let value: Value

    private let height: CGFloat = 44
    private let gap: CGFloat = 10
    private let trailingWidth: CGFloat = 40
    private let dayWidth: CGFloat = 48

    var body: some View {
        HStack(spacing: gap) {
            Text(name)
                .foregroundStyle(Tokens.Color.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            // On one line: the name gives way first.
            value
                .lineLimit(1)
                .fixedSize()
            if let trailing {
                Text(trailing.text)
                    .font(trailingIsDay ? Tokens.Typography.helper : Tokens.Typography.value)
                    .foregroundStyle(trailing.color)
                    .frame(width: trailingIsDay ? dayWidth : trailingWidth, alignment: .trailing)
            }
        }
        .font(Tokens.Typography.value)
        .frame(minHeight: height)
    }
}

/// The text in the text's ink, then the rest in grey: "245 → 295", "612 of 651 as prescribed".
func summaryValue(_ rest: String, strong: String?, strongFirst: Bool = true) -> Text {
    let strongText = Text(strong ?? "").foregroundStyle(Tokens.Color.text)
    let restText = Text(rest).foregroundStyle(Tokens.Color.textSecondary)
    return strongFirst ? Text("\(strongText)\(restText)") : Text("\(restText)\(strongText)")
}
