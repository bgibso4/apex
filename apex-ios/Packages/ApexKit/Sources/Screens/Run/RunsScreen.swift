import ScreenModels
import SwiftUI
import TestSupport

/// Runs, pushed from the Run tab's Show all (run-decisions 9a): a card a month, newest first, its name over it with
/// what it adds up to at the right, the tab's rows inside; a row opens its run's detail sheet, which the tab's stack
/// presents. Made from the tab's own read, so a save or a delete shows at once.
/// Design: design/export/app/run.dc.html, the Runs page: the column `gap:8px`; a month `gap:10px`, its label
/// `margin:0 2px -2px` (8 more above every month but the first: `8px 2px -2px`); the card `padding:0 16px`.
struct RunsScreen: View {
    @Bindable var model: RunModel

    private enum Metric {
        static let gap: CGFloat = 8
        static let monthTop: CGFloat = 8
    }

    var body: some View {
        PushedPage(title: "Runs") {
            VStack(alignment: .leading, spacing: Metric.gap) {
                switch model.page {
                case .loaded(let page)?:
                    ForEach(Array(page.months.enumerated()), id: \.element.id) { index, month in
                        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                            SectionLabel(text: month.name, note: month.note)
                            Card(padding: .card(top: 0, bottom: 0)) {
                                VStack(spacing: 0) { RunRows(rows: month.rows, open: model.open) }
                            }
                        }
                        .padding(.top, index == 0 ? 0 : Metric.monthTop)
                    }
                case .failed(let failure)?: StorageFailedView(failure: failure)
                // Pushed from the tab, which has read.
                case nil: EmptyView()
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
    }
}

#Preview("run.runs") {
    RootScreen(model: DesignedState.runRuns.appModel())
}
