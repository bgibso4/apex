import ScreenModels
import SwiftUI
import TestSupport

/// Trends, pushed from the Run tab's trend tiles (run-decisions 7b, 8a, 26a, 27c): Progress's range control and its
/// chips, scrolling with the page; the caption, "Averages" or the picked week's; then the five graphs, each with its
/// number. A finger on any graph picks its week on all five, and lifting it brings the averages back. It moves as
/// Progress does (Motion Explorations turn 7, Locked): a chip morphs the graphs over 600 ms and counts the numbers
/// (u1); an arrow slides the range's label and everything under the chips 40 pt in from the side stepped toward, over
/// 420 ms, the graphs morphing inside it (u2).
/// Design: design/export/app/run.dc.html, the Trends page: the column `gap:8px`; the range's row 24 tall, past the
/// page's edge by 8 (`margin:0 -8px 0 0`); the chips 28 tall (`size.segment-compact`); the caption `margin:2px 2px -2px`, white while a week
/// is picked (`capFg`); the plots 84, 52, 84, 72 and 72 high.
struct RunTrendsScreen: View {
    let model: RunTrendsModel

    private enum Metric {
        static let gap: CGFloat = 8
        static let period: CGFloat = 24
        static let periodPastEdge: CGFloat = 8
        static let captionInset: CGFloat = 2
        /// Distance / week, Runs / week, Pace, Pain during, Pain after.
        static let heights: [CGFloat] = [84, 52, 84, 72, 72]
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
            back: { withAnimation(Tokens.Motion.periodSlide) { model.back() } },
            forward: { withAnimation(Tokens.Motion.periodSlide) { model.forward() } }
        )
        .frame(maxWidth: .infinity, minHeight: Metric.period, maxHeight: Metric.period, alignment: .trailing)
        .padding(.trailing, -Metric.periodPastEdge)
        SegmentSwitch(
            segments: ProgressChip.allCases.map { ($0.title, $0) },
            selection: Binding {
                model.chip
            } set: { chip in
                withAnimation(Tokens.Motion.chartRange) { model.pick(chip) }
            },
            segmentHeight: Tokens.Size.segmentCompact
        )
        graphs(page)
            .turnsIn(model.turns)
    }

    /// The caption and the graphs: what an arrow slides in (the demo's column under the chips, `trSlide`).
    private func graphs(_ page: RunTrendsPage) -> some View {
        VStack(alignment: .leading, spacing: Metric.gap) {
            Eyebrow(text: page.caption, color: page.isPicked ? Tokens.Color.text : Tokens.Color.textMuted)
                .padding(.horizontal, Metric.captionInset)
                .padding(.top, Metric.captionInset)
                .padding(.bottom, -Metric.captionInset)
            ForEach(Array(zip(page.graphs, Metric.heights)), id: \.0.id) { graph, height in
                RunGraphCard(
                    graph: graph,
                    height: height,
                    week: page.week(at:),
                    pick: model.pick(week:),
                    release: model.release)
            }
        }
    }
}

#Preview("run.trends") {
    RootScreen(model: DesignedState.runTrends.appModel())
}
