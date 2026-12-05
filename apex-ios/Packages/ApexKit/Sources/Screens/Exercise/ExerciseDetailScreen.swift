import ScreenModels
import SwiftUI

/// Exercise detail: the exercise's name with the body parts it trains under it, the period at the right over its
/// chips, the est. 1RM card, Rep records and Sessions (exercise-decisions, the Locked tables; exercise-detail-notes;
/// plan 2026-12-02-exercise-detail), then the Note card (no note, no card) and Resources, always there for its Add
/// link. Another section with nothing in it is left out, as no demo draws one empty. Remove's Undo is a bar at the
/// foot of the page while it is offered.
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
        PushedPage(title: model.title, subtitle: model.subheader, wrapsSmallTitle: true, barLine: model.archivedLine) {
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
        .toolbar { ToolbarItem(placement: .topBarTrailing) { menu } }
        .failureAlert(ExerciseDetailModel.writeFailureTitle, failure: $model.writeFailure)
        .sheet(item: $model.editing) { EditExerciseSheet(model: $0) }
        .sheet(item: $model.settingMax) { SetMaxSheet(model: $0) }
        .sheet(isPresented: Binding(holding: $model.linkBeingAdded)) { LinkSheet(model: model, mode: .add) }
        .sheet(isPresented: Binding(holding: $model.linkBeingEdited)) { LinkSheet(model: model, mode: .edit) }
        .overlay(alignment: .bottom) {
            if let removed = model.removedLink {
                UndoBar(text: "Removed \(removed.title)", undo: model.undoRemove, gone: model.forgetRemoved)
                    .id(removed.id)
            }
        }
    }

    /// ••• (the demo's, Apple's menu with an icon at each row's right: "Decided by Ben", 2026-12-01): Edit exercise,
    /// Set est. 1RM on a main lift (e1a), a rule, then Archive, which asks first, or Unarchive, while it is
    /// archived, which asks nothing.
    private var menu: some View {
        Menu("More", systemImage: "ellipsis") {
            Button("Edit exercise", systemImage: "pencil", action: model.openEdit)
            if model.canSetMax {
                Button("Set est. 1RM", systemImage: "gauge.with.dots.needle.33percent", action: model.openSetMax)
                Divider()
            }
            if model.isArchived {
                Button("Unarchive", systemImage: "tray.and.arrow.up", action: model.unarchive)
            } else {
                Button("Archive", systemImage: "archivebox", action: model.askToArchive)
            }
        }
        .tint(Tokens.Color.text)
        .accessibilityIdentifier("exercise.more")
        // Apple's dialog on the menu's button, as the overview's and Session detail's. Its button reads "Archive", in
        // blue, not red, since nothing is lost; the exercise's name goes in the message (Ben, 2026-12-03: decisions
        // page, card 28).
        .confirmationDialog(
            "Archive \(model.title)?",
            isPresented: $model.isAskingToArchive,
            titleVisibility: .hidden
        ) {
            Button("Archive", action: model.archive)
        } message: {
            Text(
                "\(model.title) leaves your lists and workouts. Its history and records stay; bring it back from "
                    + "Archived.")
        }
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
        Group {
            if page.isMainLift {
                EstimatedMaxCard(page: page, explanationOpen: $model.explanationOpen)
            } else if let weight = page.weight {
                WeightCard(weight: weight)
            }
        }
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
        if let note = model.note {
            section("Note") {
                Card { SessionNoteLine(note) }
            }
        }
        section("Resources") { ResourcesCard(model: model) }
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
