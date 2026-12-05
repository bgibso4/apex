import ScreenModels
import SwiftUI
import TestSupport

/// Session detail: a finished workout read whole. The date is the title (turn 1), then the top card, That day,
/// the PRs (Workout complete's: Ben, 2026-12-01), the workout's note, the exercises and the protocols. ••• holds Delete session, asked
/// in the system's dialog (turn 9: "••• › Delete session › standard iOS confirmation"). Pushed from History's row,
/// the done card and Workout complete.
/// Design: Session Detail Demo (design/export/app/session.dc.html), session-decisions (the Locked table). The
/// page's column is the demo's (`gap:10px`), a section's label 14 above it (`margin:14px 2px -2px`).
struct SessionDetailScreen: View {
    @Bindable var model: SessionDetailModel

    private enum Metric {
        /// The demo's column gap.
        static let gap: CGFloat = 10
        /// A section label's own `margin-top:14px`, over the column's gap.
        static let sectionTop: CGFloat = 14
        /// A label's `margin-bottom:-2px`, under the column's gap.
        static let labelToCard: CGFloat = 8
        /// Cards in one section: the column's gap and a later card's `margin-top:2px`.
        static let cardToCard: CGFloat = 12
        /// The Notes card's `padding:12px 16px`.
        static let note = EdgeInsets.card(top: 12, bottom: 12)
    }

    var body: some View {
        Group {
            switch model.page {
            case .loaded(let page?):
                if let draft = model.draft { editing(page, draft) } else { content(page) }
            case .loaded(nil): Color.clear
            case .failed(let failure):
                StorageFailedView(failure: failure)
                    .padding(.horizontal, Tokens.Spacing.screenPadding)
                    .navigationTitle("Session")
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
        .background { ScreenField() }
        // Read again when shown after storage rang (the model's stale flag), as History is.
        .onAppear(perform: model.appear)
        .failureAlert("Could not change the session", failure: $model.failure)
    }

    private func content(_ page: SessionDetailPage) -> some View {
        PushedPage(title: page.title) {
            VStack(alignment: .leading, spacing: Metric.gap) {
                SessionHeadingCard(heading: page.heading)
                if let thatDay = page.thatDay {
                    section("That day") { ThatDayCard(thatDay: thatDay, cardio: page.cardio) }
                }
                // Workout complete's PRs, after That day (Ben, 2026-12-01).
                if !page.heading.records.isEmpty {
                    section("PRs", note: "\(page.heading.records.count)") {
                        RecordsCard(records: page.heading.records)
                    }
                }
                // The workout's note after the PRs (a default: the demo puts it right after That day, Ben the PRs).
                if let note = page.note {
                    section("Notes") {
                        Card(padding: Metric.note) { NoteLine(note) }
                    }
                }
                if !page.exercises.isEmpty {
                    section("Exercises", note: "\(page.exercises.count)") {
                        exercises(page.exercises)
                    }
                }
                if !page.protocols.isEmpty {
                    section("Protocols", note: page.protocolCount) {
                        SessionProtocolsCard(groups: page.protocols)
                    }
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // Apple's own menu, the icon at each row's right (APEX README, Menus: "Action menus (Session
                // detail •••) put the icon on the right of each row").
                Menu("More", systemImage: "ellipsis") {
                    Button("Edit session", systemImage: "pencil", action: model.startEditing)
                    Button("Delete session", systemImage: "trash", role: .destructive, action: model.askToDelete)
                }
                .tint(Tokens.Color.text)
                .accessibilityIdentifier("session.more")
                // Apple's dialog, its button in system red (APEX README, Deletes), on the menu's button as the
                // overview's: iOS 27 draws it as a bubble pointing at what it is attached to.
                .confirmationDialog(
                    "Delete session?",
                    isPresented: $model.isAskingToDelete,
                    titleVisibility: .hidden
                ) {
                    Button("Delete Session", role: .destructive, action: model.confirmDelete)
                } message: {
                    Text(page.deleteMessage)
                }
            }
        }
    }

    /// Edit session in place: close at the left (asking to discard when changed), ✓ at the right, grey glass until
    /// something changes, then blue (turn 10a); the back button is hidden while it is open.
    private func editing(_ page: SessionDetailPage, _ draft: SessionDraft) -> some View {
        PushedPage(title: "Edit session") {
            SessionEditForm(
                page: page,
                draft: Binding(get: { model.draft ?? draft }, set: model.changeDraft),
                askToRemove: model.askToRemove
            )
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Close", systemImage: "xmark", action: model.close)
                    .barMark()
                    .tint(Tokens.Color.text)
                    .confirmationDialog(
                        "Discard changes?",
                        isPresented: $model.isAskingToDiscard,
                        titleVisibility: .hidden
                    ) {
                        Button("Discard Changes", role: .destructive, action: model.discard)
                        Button("Keep Editing", role: .cancel) {}
                    } message: {
                        Text("Discard your changes to this session?")
                    }
            }
            ToolbarItem(placement: .topBarTrailing) {
                if draft.isChanged {
                    Button("Save", systemImage: "checkmark", action: model.save)
                        .barMark()
                        .buttonStyle(.glassProminent)
                        .tint(Tokens.Color.accent)
                } else {
                    Button("Save", systemImage: "checkmark") {}
                        .barMark()
                        .tint(Tokens.Color.textMuted)
                }
            }
        }
        .confirmationDialog(
            "Remove exercise?",
            isPresented: Binding(get: { model.removing != nil }, set: { if !$0 { model.removing = nil } }),
            titleVisibility: .hidden,
            presenting: model.removing
        ) { _ in
            Button("Remove Exercise", role: .destructive, action: model.confirmRemove)
        } message: { card in
            Text(card.removeMessage)
        }
    }

    /// The exercises' cards, each opening its Exercise detail (the demo's `data-nav="exercise"`) and pressing as a
    /// card that opens something does.
    private func exercises(_ cards: [SessionExerciseCard]) -> some View {
        VStack(spacing: Metric.cardToCard) {
            ForEach(cards) { card in
                Button {
                    model.open(card)
                } label: {
                    SessionExerciseCardView(card: card)
                }
                .buttonStyle(.cardPress)
                // Opened from a row of its Exercise detail: the page opens at this card.
                .restsThePageHere(card.id == model.focus)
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

#Preview("session.read") {
    RootScreen(model: DesignedState.sessionRead.appModel())
}

#Preview("session.edit") {
    RootScreen(model: DesignedState.sessionEdit.appModel())
}
