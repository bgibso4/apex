import ScreenModels
import SwiftUI
import TestSupport

/// The Progress tab's landing: the period under the title, its chips, then Strength · Consistency · Protocols, the
/// main lifts, All exercises, Recent PRs and Training (progress-decisions, the Locked table; plan
/// 2026-12-02-progress). A chip morphs the charts and counts the numbers; an arrow slides the period in from its side.
/// A tile opens its Exercise detail; All exercises pushes its screen (segment 14).
/// Design: design/export/app/progress.dc.html. The page's column is the demo's (`gap:10px`), a section's label 14
/// above it and 8 over its card (`margin:14px 2px -2px`).
struct ProgressScreen: View {
    @Bindable var model: ProgressModel

    private static let title = "Progress"

    private enum Metric {
        static let gap: CGFloat = 10
        /// The period's row: `height:24px`, pulled into the title's row and past the page's edge
        /// (`margin:-10px -8px 0 0`), the chips `margin-bottom:2px` and the column's gap under it.
        static let period: CGFloat = 24
        static let periodIntoTitle: CGFloat = 10
        static let periodPastEdge: CGFloat = 8
        static let periodToChips: CGFloat = 12
        /// The chips: `height:28px`.
        static let chip: CGFloat = 28
        /// The hero card: `padding:12px 0`.
        static let hero = EdgeInsets.card(top: 12, bottom: 12, sides: 0)
        static let sectionTop: CGFloat = 14
        static let labelToCard: CGFloat = 8
        /// The tiles: `gap:12px` (r1b), and All exercises 12 under them (`margin-top:2px`).
        static let tiles: CGFloat = 12
        static let exercisesTop: CGFloat = 2
        /// All exercises: `min-height:56px;gap:10px`, its line `margin-top:2px`.
        static let exercises: CGFloat = 56
        static let exercisesLine: CGFloat = 2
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
            .navigationDestination(for: ProgressDestination.self) { destination in
                switch destination {
                case .allExercises(let exercises): AllExercisesScreen(model: exercises)
                case .archivedExercises(let exercises): ArchivedExercisesScreen(model: exercises)
                case .exercise(let detail, let subpage): ExerciseDetailPages(model: detail, subpage: subpage)
                case .sessionDetail(let detail): SessionDetailScreen(model: detail)
                case .pastPrograms(let past): PastProgramsScreen(model: past)
                case .summary(let summary): ProgramSummaryScreen(model: summary)
                }
            }
        }
    }

    private func content(_ page: ProgressPage) -> some View {
        VStack(alignment: .leading, spacing: Metric.gap) {
            VStack(spacing: Metric.periodToChips) {
                PeriodControl(
                    label: page.label,
                    canGoBack: page.canGoBack,
                    canGoForward: page.canGoForward,
                    turns: model.turns,
                    // An arrow morphs the charts and counts the numbers as the page slides in (motion 23a).
                    back: { withAnimation(Tokens.Motion.periodSlide) { model.back() } },
                    forward: { withAnimation(Tokens.Motion.periodSlide) { model.forward() } }
                )
                .frame(maxWidth: .infinity, minHeight: Metric.period, maxHeight: Metric.period, alignment: .trailing)
                .padding(.top, -Metric.periodIntoTitle)
                .padding(.trailing, -Metric.periodPastEdge)
                SegmentSwitch(
                    segments: ProgressChip.allCases.map { ($0.title, $0) },
                    // A chip morphs the charts over 600 ms and counts the numbers (motion 23a).
                    selection: Binding {
                        model.chip
                    } set: { chip in
                        withAnimation(Tokens.Motion.chartRange) { model.pick(chip) }
                    },
                    segmentHeight: Metric.chip,
                    lit: Tokens.Color.chipLit
                )
            }
            sections(page)
                .turnsIn(model.turns)
        }
    }

    /// Everything under the chips: what an arrow slides in.
    private func sections(_ page: ProgressPage) -> some View {
        VStack(alignment: .leading, spacing: Metric.gap) {
            Card(padding: Metric.hero) { StatCells(stats: page.hero) }
            if !page.lifts.isEmpty {
                section("Main lifts", note: page.dates) {
                    grid(page.lifts) { tile in
                        Button {
                            model.open(tile)
                        } label: {
                            LiftTileView(tile: tile)
                        }
                        .buttonStyle(.cardPress)
                    }
                }
            }
            exercises(page.exercises)
                .padding(.top, page.lifts.isEmpty ? 0 : Metric.exercisesTop)
            if !page.records.isEmpty {
                section("Recent PRs", action: model.recordsHeader) {
                    RecentRecordsCard(
                        records: model.shownRecords, foot: model.recordsFoot, toggle: toggleRecords, open: model.open)
                }
            }
            section("Training", note: page.training.note) {
                grid(page.training.tiles) { TrainingTileView(tile: $0) }
            }
            // At the foot, after Training: every program, whatever the period (decisions 2026-12-04-past-programs).
            if let past = model.pastPrograms {
                section("Past programs") {
                    PastProgramsCard(model: past, openLatest: model.openLatestProgram, openAll: model.openPastPrograms)
                }
            }
        }
    }

    private func toggleRecords() {
        withAnimation(Tokens.Motion.smooth) { model.toggleRecords() }
    }

    /// Two tiles to a row.
    private func grid<Item: Identifiable>(_ items: [Item], @ViewBuilder tile: @escaping (Item) -> some View)
        -> some View
    {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: Metric.tiles), count: 2), spacing: Metric.tiles
        ) {
            ForEach(items) { tile($0) }
        }
    }

    /// All exercises: pushes All exercises (segment 14), pressing in as a card that opens something does.
    private func exercises(_ line: String) -> some View {
        Button(action: model.openAllExercises) { exercisesCard(line) }
            .buttonStyle(.cardPress)
            .accessibilityIdentifier("progress.allExercises")
    }

    private func exercisesCard(_ line: String) -> some View {
        Card(padding: .card(top: 0, bottom: 0)) {
            HStack(spacing: Metric.gap) {
                VStack(alignment: .leading, spacing: Metric.exercisesLine) {
                    Text("All exercises")
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.text)
                    Text(line)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textMuted)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(Tokens.Typography.eyebrow)
                    .foregroundStyle(Tokens.Color.textMuted)
            }
            .frame(minHeight: Metric.exercises)
        }
    }

    /// A section: its label, with a note at its right or, for Recent PRs once open, Show fewer; then its card.
    private func section(
        _ title: String, note: String? = nil, action: String? = nil, @ViewBuilder card: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: Metric.labelToCard) {
            SectionLabel(text: title, note: note)
                .overlay(alignment: .trailing) {
                    if let action {
                        Button(action, action: toggleRecords)
                            .buttonStyle(.plain)
                            .font(Tokens.Typography.metricLabel)
                            .foregroundStyle(Tokens.Color.textSecondary)
                    }
                }
            card()
        }
        .padding(.top, Metric.sectionTop)
    }
}

#Preview("progress.sixMonths") {
    RootScreen(model: DesignedState.progressSixMonths.appModel())
}

#Preview("progress.kilograms") {
    RootScreen(model: DesignedState.progressKilograms.appModel())
}
