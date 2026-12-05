import ScreenModels
import SwiftUI
import TestSupport
import Training

/// The Program summary: the calm report of a run, titled the program's name (summary-decisions, the Locked table).
/// Pushed from Home's program-complete card and its ended program's card, and in the overview's place once End
/// program has ended its run. Read only: scroll it. Its order is turn 4's: the top card, Main lifts, Personal
/// records, Cardio (the demo's place for it, Program Summary Demo `:26`), Recovery, Protocols, Adherence, Body part
/// balance.
/// Design: design/export/app/summary.dc.html, summaryEnded.dc.html. The page's column is the demo's (`gap:10px`), a
/// section's label 12 above it (`padding:12px 4px 0;margin-bottom:-2px`).
struct ProgramSummaryScreen: View {
    @Bindable var model: ProgramSummaryModel

    private enum Metric {
        static let gap: CGFloat = 10
        /// A section label's `padding-top:12px`, over the column's gap.
        static let sectionTop: CGFloat = 12
        /// A label's `margin-bottom:-2px`, under the column's gap.
        static let labelToCard: CGFloat = 8
        /// A card of rows: `padding:2px 16px`.
        static let rows = EdgeInsets.card(top: 2, bottom: 2)
        /// Personal records' card: `padding:0 16px`, its foot the last row or Show 2 more (r7).
        static let records = EdgeInsets.card(top: 0, bottom: 0)
        /// Protocols' card: `padding:0 16px 4px`.
        static let protocols = EdgeInsets.card(top: 0, bottom: 4)
        /// A group's label inside a card: `padding:12px 0 2px`.
        static let groupTop: CGFloat = 12
        static let groupBottom: CGFloat = 2
        /// Show 2 more: `height:44px`.
        static let toggle: CGFloat = 44
        /// A protocol's row: `padding:10px 0;gap:6px`, its bar `height:4px`.
        static let protocolPadding: CGFloat = 10
        static let protocolGap: CGFloat = 6
        static let protocolBar: CGFloat = 4
    }

    var body: some View {
        PushedPage(title: model.title) {
            VStack(alignment: .leading, spacing: Metric.gap) {
                switch model.page {
                case .loaded(let summary): content(summary)
                case .failed(let failure): StorageFailedView(failure: failure)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
    }

    @ViewBuilder
    private func content(_ summary: ProgramSummary) -> some View {
        SummaryTopCard(top: summary.top, replay: model.replay)
            // For the journeys.
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("summary.top")
        if !summary.mainLifts.isEmpty {
            section("Main lifts", note: "Start → end") {
                rows(summary.mainLifts) { lift in
                    opening(lift.exercise) {
                        SummaryRow(name: lift.name, trailing: trailing(of: lift.change)) {
                            summaryValue("\(lift.start) → ", strong: lift.end, strongFirst: false)
                        }
                    }
                }
            }
        }
        if !summary.records.isEmpty {
            section("Personal records", note: "\(summary.records.count)") { records(summary.records) }
        }
        if !summary.cardio.isEmpty {
            section("Cardio") {
                rows(summary.cardio) { line in
                    SummaryRow(name: line.label) { summaryValue(line.rest, strong: line.strong) }
                }
            }
        }
        if let recovery = model.recovery {
            section("Recovery", note: "By block") { SummaryRecoveryCard(recovery: recovery) }
        }
        if !summary.protocols.isEmpty {
            section("Protocols", note: "Sessions done") { protocols(summary.protocols) }
        }
        section("Adherence") {
            rows(summary.adherence) { line in
                SummaryRow(name: line.label) { summaryValue(line.rest, strong: line.strong) }
            }
        }
        if !summary.bodyParts.isEmpty {
            section("Body part balance", note: "Working sets") {
                Card(padding: Metric.rows) { SummaryBodyPartRows(rows: summary.bodyParts) }
            }
        }
    }

    /// Estimated 1RM, every rise shown, then Rep records, three and the rest in place behind Show N more (turn 5).
    private func records(_ records: RunRecords) -> some View {
        Card(padding: Metric.records) {
            VStack(alignment: .leading, spacing: 0) {
                if !records.estimatedMaxes.isEmpty {
                    groupLabel("Estimated 1RM")
                    ForEach(Array(records.estimatedMaxes.enumerated()), id: \.element.id) { index, record in
                        if index > 0 { Hairline() }
                        opening(record.exercise) {
                            SummaryRow(name: record.name, trailing: (record.rise, Tokens.Color.moss)) {
                                summaryValue("", strong: record.value)
                            }
                        }
                    }
                }
                if !records.repRecords.isEmpty {
                    groupLabel("Rep records")
                    ForEach(
                        Array(records.shownRepRecords(expanded: model.recordsExpanded).enumerated()), id: \.element.id
                    ) { index, record in
                        if index > 0 { Hairline() }
                        opening(record.exercise) {
                            SummaryRow(
                                name: record.name, trailing: (record.day, Tokens.Color.textMuted), trailingIsDay: true
                            ) {
                                summaryValue(record.reps, strong: record.weight, strongFirst: false)
                            }
                        }
                    }
                    if let toggle = records.toggle(expanded: model.recordsExpanded) {
                        Hairline()
                        Button(toggle) {
                            withAnimation(Tokens.Motion.smooth) { model.recordsExpanded.toggle() }
                        }
                        .buttonStyle(
                            DrawnButtonStyle { label in
                                label
                                    .font(Tokens.Typography.value)
                                    .foregroundStyle(Tokens.Color.textSecondary)
                                    .frame(maxWidth: .infinity, minHeight: Metric.toggle)
                            })
                    }
                }
            }
        }
    }

    /// Pre-workout, then Post-workout: each protocol done of the workouts that held it, its bar moss at 75%+.
    private func protocols(_ groups: [ProtocolGroup]) -> some View {
        Card(padding: Metric.protocols) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(groups) { group in
                    groupLabel(group.title)
                    ForEach(Array(group.rows.enumerated()), id: \.element.id) { index, row in
                        if index > 0 { Hairline() }
                        VStack(alignment: .leading, spacing: Metric.protocolGap) {
                            HStack(spacing: Metric.gap) {
                                Text(row.name)
                                    .foregroundStyle(Tokens.Color.text)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                summaryValue(" of \(row.held)", strong: "\(row.done)")
                                    .fixedSize()
                            }
                            .font(Tokens.Typography.value)
                            ShareBar(share: row.share, fill: row.isMet ? Tokens.Color.moss : Tokens.Color.textSecondary)
                                .frame(height: Metric.protocolBar)
                        }
                        .padding(.vertical, Metric.protocolPadding)
                    }
                }
            }
        }
    }

    /// "Estimated 1RM", "Pre-workout": a group's label inside its card.
    private func groupLabel(_ text: String) -> some View {
        Eyebrow(text: text)
            .padding(.top, Metric.groupTop)
            .padding(.bottom, Metric.groupBottom)
    }

    /// A lift's change: a gain in moss, a loss and Same in grey (turn 4).
    private func trailing(of change: LiftChange.Change) -> (text: String, color: Color) {
        switch change {
        case .gain(let text): (text, Tokens.Color.moss)
        case .loss(let text): (text, Tokens.Color.textSecondary)
        case .same: ("Same", Tokens.Color.textMuted)
        }
    }

    /// A row that opens its lift's Exercise detail (the demo's `data-nav="exercise"` on each Main lifts, est. 1RM
    /// and rep-record row), pressing as the app's other rows do.
    private func opening(_ exercise: Exercise, @ViewBuilder row: () -> some View) -> some View {
        Button {
            model.open(exercise)
        } label: {
            row().contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// A card of rows with a hairline between them.
    private func rows<Item: Identifiable>(
        _ items: [Item], @ViewBuilder row: @escaping (Item) -> some View
    ) -> some View {
        Card(padding: Metric.rows) {
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    if index > 0 { Hairline() }
                    row(item)
                }
            }
        }
    }

    private func section(_ title: String, note: String? = nil, @ViewBuilder card: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Metric.labelToCard) {
            SectionLabel(text: title, note: note)
            card()
        }
        .padding(.top, Metric.sectionTop)
    }
}

#Preview("summary.finished") {
    RootScreen(model: DesignedState.summaryFinished.appModel())
}
