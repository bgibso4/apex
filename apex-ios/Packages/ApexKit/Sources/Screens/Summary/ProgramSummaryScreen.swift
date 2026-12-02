import ScreenModels
import SwiftUI
import TestSupport

/// The Program summary: the calm report of a run, titled the program's name (summary-decisions, the Locked table).
/// Pushed from Home's program-complete card and its ended program's card, and in the overview's place once End
/// program has ended its run. Read only: scroll it. Its order is turn 4's: the top card, Main lifts, Personal
/// records, Recovery, Protocols, Adherence, Body part balance (Personal records, Protocols, Recovery and Body part
/// balance come in their own pull requests; Cardio waits until cardio is logged).
/// Design: design/export/app/summary.dc.html, summaryEnded.dc.html. The page's column is the demo's (`gap:10px`), a
/// section's label 12 above it (`padding:12px 4px 0;margin-bottom:-2px`).
struct ProgramSummaryScreen: View {
    let model: ProgramSummaryModel

    private enum Metric {
        static let gap: CGFloat = 10
        /// A section label's `padding-top:12px`, over the column's gap.
        static let sectionTop: CGFloat = 12
        /// A label's `margin-bottom:-2px`, under the column's gap.
        static let labelToCard: CGFloat = 8
        /// A card of rows: `padding:2px 16px`.
        static let rows = EdgeInsets.card(top: 2, bottom: 2)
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
        SummaryTopCard(top: summary.top)
            // For the journeys.
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("summary.top")
        if !summary.mainLifts.isEmpty {
            section("Main lifts", note: "Start → end") {
                rows(summary.mainLifts) { lift in
                    SummaryRow(name: lift.name, trailing: trailing(of: lift.change)) {
                        summaryValue("\(lift.start) → ", strong: lift.end, strongFirst: false)
                    }
                }
            }
        }
        section("Adherence") {
            rows(summary.adherence) { line in
                SummaryRow(name: line.label) { summaryValue(line.rest, strong: line.strong) }
            }
        }
    }

    /// A lift's change: a gain in moss, a loss and Same in grey (turn 4).
    private func trailing(of change: LiftChange.Change) -> (text: String, color: Color) {
        switch change {
        case .gain(let text): (text, Tokens.Color.moss)
        case .loss(let text): (text, Tokens.Color.textSecondary)
        case .same: ("Same", Tokens.Color.textMuted)
        }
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
