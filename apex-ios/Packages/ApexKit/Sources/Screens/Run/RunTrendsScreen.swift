import ScreenModels
import SwiftUI
import TestSupport

/// Trends, pushed from the Run tab's trend tiles (run-decisions 7b, 8a, 26a, 27c): Progress's range control and its
/// chips, scrolling with the page; the caption, "Averages" or the picked week's; then the five graphs, each with its
/// number. A finger on any graph picks its week on all five, and lifting it brings the averages back. No motion of
/// its own yet (plan 2026-12-03-run-tab, PR 4: u1, u2); the range label slides as `PeriodControl` slides it.
/// Design: design/export/app/run.dc.html, the Trends page: the column `gap:8px`; the range's row 24 tall, past the
/// page's edge by 8 (`margin:0 -8px 0 0`); the chips 28 tall; the caption `margin:2px 2px -2px`, white while a week
/// is picked (`capFg`); the plots 84, 52, 84, 72 and 72 high.
struct RunTrendsScreen: View {
    @Bindable var model: RunTrendsModel

    private enum Metric {
        static let gap: CGFloat = 8
        static let period: CGFloat = 24
        static let periodPastEdge: CGFloat = 8
        static let chip: CGFloat = 28
        static let captionInset: CGFloat = 2
        /// Distance / week, Runs / week, Pace, Pain during, Pain after.
        static let heights: [CGFloat] = [84, 52, 84, 72, 72]
        static let height: CGFloat = 72
    }

    var body: some View {
        PushedPage(title: "Trends") {
            VStack(alignment: .leading, spacing: Metric.gap) {
                switch model.page {
                case .loaded(let page): content(page)
                case .failed(let failure): StorageFailedView(failure: failure)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
    }

    @ViewBuilder private func content(_ page: RunTrendsPage) -> some View {
        PeriodControl(
            label: page.label,
            canGoBack: page.canGoBack,
            canGoForward: page.canGoForward,
            turns: model.turns,
            back: model.back,
            forward: model.forward
        )
        .frame(maxWidth: .infinity, minHeight: Metric.period, maxHeight: Metric.period, alignment: .trailing)
        .padding(.trailing, -Metric.periodPastEdge)
        SegmentSwitch(
            segments: ProgressChip.allCases.map { ($0.title, $0) },
            selection: Binding {
                model.chip
            } set: {
                model.pick($0)
            },
            segmentHeight: Metric.chip
        )
        Eyebrow(text: page.caption, color: page.isPicked ? Tokens.Color.text : Tokens.Color.textMuted)
            .padding(.horizontal, Metric.captionInset)
            .padding(.top, Metric.captionInset)
            .padding(.bottom, -Metric.captionInset)
        ForEach(Array(page.graphs.enumerated()), id: \.element.id) { index, graph in
            RunGraphCard(
                graph: graph,
                height: Metric.heights.indices.contains(index) ? Metric.heights[index] : Metric.height,
                week: page.week(at:),
                pick: model.pick(week:),
                release: model.release)
        }
    }
}

#Preview("run.trends") {
    RootScreen(model: DesignedState.runTrends.appModel())
}
