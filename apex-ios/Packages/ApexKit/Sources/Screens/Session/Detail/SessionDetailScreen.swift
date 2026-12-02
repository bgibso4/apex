import ScreenModels
import SwiftUI
import TestSupport

/// Session detail: a finished workout read whole. The date is the title (turn 1), then the top card, That day,
/// the exercises and the protocols. ••• holds Delete session, asked in the system's dialog (turn 9: "••• › Delete
/// session › standard iOS confirmation"). Pushed from History's row, the done card and Workout complete.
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
    }

    var body: some View {
        Group {
            switch model.page {
            case .loaded(let page?): content(page)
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
                    section("That day") { ThatDayCard(thatDay: thatDay) }
                }
                if !page.exercises.isEmpty {
                    section("Exercises", note: "\(page.exercises.count)") {
                        VStack(spacing: Metric.cardToCard) {
                            ForEach(page.exercises) { SessionExerciseCardView(card: $0) }
                        }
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
