import ScreenModels
import SwiftUI
import TestSupport

/// The Run tab: Last run with Log a run, Recent runs with Show all, and the Trends tiles (run-decisions, the tab;
/// plan 2026-12-03-run-tab). Log a run, a run's detail, Runs and Trends come in the segment's next pull requests.
/// Design: design/export/app/run.dc.html. The page's column is the demo's (`gap:10px`), a section's label 14 above
/// it and 8 over its card (`margin:14px 2px -2px`), as Progress's.
struct RunScreen: View {
    @Bindable var model: RunModel

    private static let title = "Run"

    private enum Metric {
        static let gap: CGFloat = 10
        static let sectionTop: CGFloat = 14
        static let labelToCard: CGFloat = 8
        /// The tiles: `gap:12px`.
        static let tiles: CGFloat = 12
    }

    var body: some View {
        NavigationStack {
            TabPage {
                Text(Self.title)
                    .font(Tokens.Typography.tabTitle)
                    .foregroundStyle(Tokens.Color.text)
            } small: {
                Text(Self.title)
                    .font(Tokens.Typography.screenTitle)
                    .foregroundStyle(Tokens.Color.text)
            } content: {
                switch model.page {
                case .loaded(let page)?: content(page)
                case .failed(let failure)?:
                    StorageFailedView(failure: failure)
                        .padding(.top, Tokens.Spacing.cardGap)
                // Not read until the tab is first shown.
                case nil: EmptyView()
                }
            }
            .background { ScreenField() }
            .onAppear { model.appear() }
        }
    }

    private func content(_ page: RunPage) -> some View {
        VStack(alignment: .leading, spacing: Metric.gap) {
            LastRunCardView(lastRun: page.lastRun)
            if !page.recent.isEmpty {
                section("Recent runs") { recent(page) }
            }
            if !page.tiles.isEmpty {
                section("Trends", note: "\(RunTile.weeks) weeks") {
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: Metric.tiles), count: 2),
                        spacing: Metric.tiles
                    ) {
                        ForEach(page.tiles) { tile in
                            ChartTile(title: tile.title, value: tile.value, unit: tile.unit) {
                                RunTrendChart(chart: tile.chart)
                            } foot: {
                                switch tile.foot {
                                case .line(let line): Text(line)
                                case .legend: PainLegend()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    /// The four latest runs, then Show all.
    private func recent(_ page: RunPage) -> some View {
        Card(padding: .card(top: 0, bottom: 0)) {
            VStack(spacing: 0) {
                ForEach(Array(page.recent.enumerated()), id: \.element.id) { index, row in
                    if index > 0 { Hairline() }
                    RunRowView(row: row)
                }
                Hairline()
                Text(page.showAll)
                    .font(Tokens.Typography.value)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: Tokens.Size.tapTarget)
            }
        }
    }

    private func section(
        _ title: String, note: String? = nil, @ViewBuilder card: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: Metric.labelToCard) {
            SectionLabel(text: title, note: note)
            card()
        }
        .padding(.top, Metric.sectionTop)
    }
}

#Preview("run.tab") {
    RootScreen(model: DesignedState.runTab.appModel())
}
