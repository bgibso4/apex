import SwiftUI

/// History's search: the full width under the bar, a capsule on the tonal fill with the glass's grey prompt.
/// Design: history-decisions, "Filter placement" ("Search keeps the full width") and the History demo's field
/// (design/export/app/history.dc.html: `height:40px`, `padding:0 14px`, `gap:8px`, a 16 px glass, 14/500).
/// All exercises' search is the same field with its own prompt. Its keyboard has the bar's Done, as every keyboard.
struct HistorySearchField: View {
    @Binding var query: String
    var prompt = "Search sessions and lifts"
    var identifier = "history.search"
    @FocusState private var typing: Bool

    private enum Metric {
        static let height: CGFloat = 40
        static let sidePadding: CGFloat = 14
        static let gap: CGFloat = 8
        static let glass: CGFloat = 16
    }

    var body: some View {
        HStack(spacing: Metric.gap) {
            Image(systemName: "magnifyingglass")
                .resizable()
                .scaledToFit()
                .frame(width: Metric.glass, height: Metric.glass)
                .foregroundStyle(Tokens.Color.textSecondary)
            TextField(
                "",
                text: $query,
                prompt: Text(prompt).foregroundStyle(Tokens.Color.textSecondary)
            )
            .font(Tokens.Typography.field)
            .foregroundStyle(Tokens.Color.text)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .submitLabel(.search)
            .focused($typing)
            .accessibilityIdentifier(identifier)
        }
        .padding(.horizontal, Metric.sidePadding)
        .frame(height: Metric.height)
        .background(Tokens.Color.tonalFill, in: .capsule)
        .keyboardClearField()
        .keyboardForm($typing)
    }
}
