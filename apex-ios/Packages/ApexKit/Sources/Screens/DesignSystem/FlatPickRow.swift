import SwiftUI

/// A flat row to pick from, edge to edge with a line under it: the name (with the quiet "New" tag after it), its line
/// under it, and at the right what the list shows there. Add exercise's list, Swap's Suggested and Swap's list are
/// drawn with it, so they cannot drift apart (Ben, 2026-12-07: "All flat rows"). A disabled row is dimmed and takes
/// no tap; a picked one is tinted. Design: the live demo's Add and Swap sheets (design/export/app/live.dc.html: a row
/// `min-height:58px;padding:0 20px`, `gap:12px`, its line 2 under the name; the "New" tag 8 after the name).
struct FlatPickRow<Trailing: View>: View {
    let name: String
    let line: String
    var isNew = false
    /// Already where it would go (in today's workout): dimmed, and a tap does nothing.
    var isDisabled = false
    var isPicked = false
    let identifier: String
    let action: () -> Void
    @ViewBuilder let trailing: Trailing

    private typealias Metric = FlatPickRowMetric

    var body: some View {
        VStack(spacing: 0) {
            Button(action: action) {
                HStack(spacing: Metric.gap) {
                    VStack(alignment: .leading, spacing: Metric.nameToLine) {
                        HStack(spacing: Metric.tagGap) {
                            Text(name)
                                .font(Tokens.Typography.cardName)
                                .foregroundStyle(isDisabled ? Tokens.Color.textSecondary : Tokens.Color.text)
                            if isNew { Tag(text: "New", isQuiet: true) }
                        }
                        Text(line)
                            .font(Tokens.Typography.helper)
                            .foregroundStyle(isDisabled ? Tokens.Color.textMuted : Tokens.Color.textSecondary)
                            .monospacedDigit()
                    }
                    Spacer(minLength: 0)
                    trailing
                }
                .padding(.horizontal, Tokens.Spacing.screenPadding)
                .frame(minHeight: Metric.height)
                .background(isPicked ? Tokens.Color.rowPicked : .clear)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isDisabled)
            .accessibilityIdentifier(identifier)
            Hairline(color: Tokens.Color.listLine)
        }
    }
}

/// `FlatPickRow`'s measurements, outside it since a generic type holds no stored statics; what draws beside it (a
/// label's gap, New exercise's row) reads them too.
enum FlatPickRowMetric {
    /// A list of them starts 6 under what is above it (the demo's `.scroll`, `margin-top:6px`).
    static let listTop: CGFloat = 6
    static let height: CGFloat = 58
    static let gap: CGFloat = 12
    static let nameToLine: CGFloat = 2
    static let tagGap: CGFloat = 8
}
