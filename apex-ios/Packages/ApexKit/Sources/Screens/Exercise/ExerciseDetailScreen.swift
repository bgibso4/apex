import ScreenModels
import SwiftUI

/// Exercise detail: the exercise's name with the body parts it trains under it, the period at the right over its
/// chips, the est. 1RM card, Rep records and Sessions (exercise-decisions, the Locked tables; exercise-detail-notes;
/// plan 2026-12-02-exercise-detail). Read only. Resources and the Note card are not built (rule 7); a section with
/// nothing in it is left out, as no demo draws one empty.
/// Design: design/export/app/exercise.dc.html. The page's column is the demo's (`gap:10px`); the period's row 24
/// tall, past the page's edge by 8 (`margin:0 -8px 0 0`); the chips 28 tall; a section's label 14 above it and 8
/// over its card (`margin:14px 2px -2px`).
struct ExerciseDetailScreen: View {
    @Bindable var model: ExerciseDetailModel

    private enum Metric {
        static let gap: CGFloat = 10
        static let period: CGFloat = 24
        static let periodPastEdge: CGFloat = 8
        static let chip: CGFloat = 28
        static let sectionTop: CGFloat = 4
        static let labelToCard: CGFloat = 8
    }

    /// The sessions on the card; the rest are on the Sessions page (turn 9).
    static let sessionsShown = 3

    var body: some View {
        PushedPage(title: model.title, subtitle: model.subheader) {
            VStack(alignment: .leading, spacing: Metric.gap) {
                switch model.page {
                case .loaded(let page): content(page)
                case .failed(let failure): StorageFailedView(failure: failure)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
        .onAppear { model.appear() }
    }

    @ViewBuilder
    private func content(_ page: ExerciseDetailPage) -> some View {
        PeriodControl(
            label: page.label,
            canGoBack: page.canGoBack,
            canGoForward: page.canGoForward,
            turns: model.turns,
            // An arrow slides the period's label and its card in from its side, as on Progress (motion 23a).
            back: { withAnimation(Tokens.Motion.periodSlide) { model.back() } },
            forward: { withAnimation(Tokens.Motion.periodSlide) { model.forward() } }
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
        EstimatedMaxCard(page: page, explanationOpen: $model.explanationOpen)
            // The period's numbers come in with its label; Rep records and Sessions are all time and stay.
            .turnsIn(model.turns)
        if !page.records.standing.isEmpty {
            section("Rep records") {
                RepRecordsCard(records: page.records.standing, open: model.open, showAll: model.showAllRecords)
            }
        }
        if !page.sessions.isEmpty {
            section("Sessions", note: page.isMainLift ? "Est. 1RM" : "RPE") {
                sessions(page)
            }
        }
    }

    private func sessions(_ page: ExerciseDetailPage) -> some View {
        Card(padding: .card(top: 0, bottom: 0)) {
            VStack(spacing: 0) {
                let shown = page.sessions.prefix(Self.sessionsShown)
                ForEach(shown) { session in
                    if session.id != shown.first?.id { Hairline() }
                    Button {
                        model.open(session)
                    } label: {
                        ExerciseSessionRow(session: session, isMainLift: page.isMainLift)
                    }
                    .buttonStyle(.plain)
                }
                if page.sessions.count > Self.sessionsShown {
                    ShowAllFoot(action: model.showAllSessions)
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
