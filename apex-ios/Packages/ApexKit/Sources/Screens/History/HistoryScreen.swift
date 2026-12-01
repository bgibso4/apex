import ScreenModels
import SwiftUI
import TestSupport

/// History: every finished workout, newest first, grouped by run, with the search and the quick pills over it.
/// Pushed from Home's This week card until Calendar (segment 10) takes that tap and History moves to its button.
/// Design: History Demo (design/export/app/history.dc.html), history-decisions (the Locked table). The page's
/// column is the demo's (`gap:12px`, the screen's padding at the sides); the empty line's is its "Nothing matches
/// this filter." (13/400, `padding:40px 0`).
struct HistoryScreen: View {
    @Bindable var model: HistoryModel

    private enum Metric {
        static let gap: CGFloat = 12
        static let emptyPadding: CGFloat = 40
    }

    var body: some View {
        PushedPage(title: "History") {
            VStack(alignment: .leading, spacing: Metric.gap) {
                HistorySearchField(query: $model.query)
                QuickPillsRow(pill: $model.pill)
                switch model.content {
                case .groups(let groups):
                    ForEach(groups) { HistoryGroupView(group: $0) }
                case .noHistory: emptyLine("Your finished workouts show here.")
                case .nothingMatches: emptyLine("Nothing matches this filter.")
                case .failed(let failure): StorageFailedView(failure: failure)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
    }

    private func emptyLine(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Typography.note)
            .foregroundStyle(Tokens.Color.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Metric.emptyPadding)
    }
}

#Preview("history.list") {
    RootScreen(model: DesignedState.historyList.appModel())
}
