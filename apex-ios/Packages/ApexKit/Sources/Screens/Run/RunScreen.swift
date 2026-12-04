import ScreenModels
import SwiftUI
import TestSupport

/// The Run tab: Last run with Log a run, Recent runs with Show all, and the Trends tiles (run-decisions, the tab;
/// plan 2026-12-03-run-tab). Log a run opens its sheet, a row its run's detail sheet; Edit run there gives way to
/// the Log/Edit sheet. Keeping a run plays the success haptic. Show all pushes Runs and the trend tiles Trends, on
/// the tab's stack, which presents the sheets over either. What a sheet wrote shows on the tab once the sheet has
/// gone, so its motion is seen (u3, u4: the demo plays it after its sheet's close): Recent runs moves
/// (`RecentRunRows`), and Last run's run fades in when it is another (`LastRunCardView`).
/// Design: design/export/app/run.dc.html. The page's column is the demo's (`gap:10px`), a section's label 14 above
/// it and 8 over its card (`margin:14px 2px -2px`), as Progress's.
struct RunScreen: View {
    @Bindable var model: RunModel

    /// The page as it was when a sheet went up, drawn until the last sheet has gone.
    @State private var held: RunPage?

    private static let title = "Run"

    private enum Metric {
        static let gap: CGFloat = 10
        static let sectionTop: CGFloat = 14
        static let labelToCard: CGFloat = 8
        /// The tiles: `gap:12px`.
        static let tiles: CGFloat = 12
    }

    var body: some View {
        NavigationStack(path: $model.path) {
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
                case .loaded(let page)?: content(held ?? page)
                case .failed(let failure)?:
                    StorageFailedView(failure: failure)
                        .padding(.top, Tokens.Spacing.cardGap)
                // Not read until the tab is first shown.
                case nil: EmptyView()
                }
            }
            .background { ScreenField() }
            .onAppear { model.appear() }
            .navigationDestination(for: RunDestination.self) { destination in
                switch destination {
                case .runs: RunsScreen(model: model)
                case .trends(let trends): RunTrendsScreen(model: trends)
                }
            }
        }
        // One presentation for both sheets, on the stack, so a row on Runs opens its detail as the tab's do: when Edit
        // run takes the detail's place, the system closes the one and opens the other (`sheet(item:)`: a new item
        // replaces the sheet).
        .sheet(item: sheet, onDismiss: release) { sheet in
            switch sheet {
            case .detail(let detail): RunDetailSheet(model: model, detail: detail)
            case .log(let form): LogRunSheet(form: form)
            }
        }
        .sensoryFeedback(.success, trigger: model.saves)
        .onChange(of: isSheetUp) {
            if isSheetUp, case .loaded(let page)? = model.page { held = page }
        }
    }

    /// Log a run, Edit run or a run's detail is open.
    private var isSheetUp: Bool { model.logging != nil || model.detail != nil }

    /// A sheet has gone: unless another took its place (Edit run, from the detail), the page as it is now.
    private func release() {
        if !isSheetUp { held = nil }
    }

    /// The sheet open: Log a run or Edit run, else a run's detail. Closed, neither.
    private var sheet: Binding<RunSheet?> {
        Binding {
            model.logging.map(RunSheet.log) ?? model.detail.map(RunSheet.detail)
        } set: { sheet in
            guard sheet == nil else { return }
            model.logging = nil
            model.detail = nil
        }
    }

    private func content(_ page: RunPage) -> some View {
        VStack(alignment: .leading, spacing: Metric.gap) {
            LastRunCardView(lastRun: page.lastRun, log: model.openLog)
            if !page.recent.isEmpty {
                section("Recent runs") { recent(page) }
            }
            if !page.tiles.isEmpty {
                section("Trends", note: "\(RunTile.weeks) weeks") {
                    // The whole grid opens Trends (the demo's `onclick` on the grid, with no press of its own).
                    Button(action: model.openTrends) { tiles(page) }
                        .buttonStyle(.plain)
                }
            }
        }
    }

    /// The four trend tiles, two to a row.
    private func tiles(_ page: RunPage) -> some View {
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

    /// The four latest runs, then Show all.
    private func recent(_ page: RunPage) -> some View {
        Card(padding: .card(top: 0, bottom: 0)) {
            VStack(spacing: 0) {
                RecentRunRows(rows: page.recent, change: model.change, open: model.open)
                Hairline()
                Button(action: model.showAll) {
                    Text(page.showAll)
                        .font(Tokens.Typography.value)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: Tokens.Size.tapTarget)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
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

/// What `RunScreen` presents.
private enum RunSheet: Identifiable {
    case detail(RunDetail)
    case log(RunFormModel)

    var id: AnyHashable {
        switch self {
        case .detail(let detail): detail.id
        case .log(let form): form.id
        }
    }
}

#Preview("run.tab") {
    RootScreen(model: DesignedState.runTab.appModel())
}
