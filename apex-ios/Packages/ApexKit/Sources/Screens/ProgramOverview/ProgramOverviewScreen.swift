import ScreenModels
import SwiftUI
import TestSupport

/// The overview of the program the app is on: where its run stands, its weeks or its progression, and ••• at the
/// top right. While the run is paused it opens with the paused card over the top card. Design: APEX README,
/// "Lists, search, filters" › Program overview and Program actions; overview-decisions, turns 1 to 22. The menu
/// holds Change schedule (while a week follows the one the run is in), Pause program (Resume program while paused)
/// and End program, and Browse programs in a group of its own.
struct ProgramOverviewScreen: View {
    @Bindable var model: ProgramOverviewModel

    /// The demo's gap under the paused card, where the README's is 12: its page is one column 8 apart
    /// (design/export/app/program.dc.html, `gap:8px`).
    private static let pausedToTopCard: CGFloat = 8

    var body: some View {
        ProgramPage(title: model.title, content: model.content) {
            VStack(spacing: 0) {
                // The paused card grows open and closes, and the top card moves with it; what changes on the top
                // card (the week's bar, Ends) changes at once (motion-decisions turn 5, p2).
                GrowsOpen(item: model.pausedCard) { paused in
                    PausedCardView(card: paused, resume: model.resume)
                        .padding(.bottom, Self.pausedToTopCard)
                }
                OverviewTopCard(card: model.card)
            }
        }
        .background { ScreenField() }
        .onAppear { model.refresh() }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // Apple's own menu, never a drawn one (APEX README, Forms and editing).
                Menu("More", systemImage: "ellipsis") {
                    Section {
                        if model.canChangeSchedule {
                            Button("Change schedule", systemImage: "calendar", action: model.changeSchedule)
                        }
                        if model.isPaused {
                            Button("Resume program", systemImage: "play", action: model.resume)
                        } else {
                            Button("Pause program", systemImage: "pause", action: model.askToPause)
                        }
                        Button("End program", systemImage: "stop.circle", action: model.askToEnd)
                    }
                    Section {
                        Button("Browse programs", systemImage: "books.vertical", action: model.browsePrograms)
                    }
                }
                .tint(Tokens.Color.text)
                // Apple's confirmation dialog, with the title shown and a red button (overview-decisions 17a, 17c).
                // On the menu's button, because iOS 27 draws the dialog as a bubble pointing at what it is
                // attached to. Cancel is the system's own: a tap outside the bubble, with no button drawn.
                .confirmationDialog(
                    model.endQuestion?.title ?? "",
                    isPresented: Binding(holding: $model.endQuestion),
                    titleVisibility: .visible,
                    presenting: model.endQuestion
                ) { question in
                    Button(question.confirm, role: .destructive, action: model.confirmEnd)
                } message: { question in
                    Text(question.message)
                }
                // The same dialog for Pause program, with one plain button and no message (overview-decisions
                // 20b; the README names a title and a button).
                .confirmationDialog(
                    model.pauseQuestion?.title ?? "",
                    isPresented: Binding(holding: $model.pauseQuestion),
                    titleVisibility: .visible,
                    presenting: model.pauseQuestion
                ) { question in
                    Button(question.confirm, action: model.confirmPause)
                }
            }
        }
        .failureAlert(model.failureTitle, failure: $model.failure)
        .sheet(item: $model.schedule) { schedule in
            ChangeScheduleSheet(model: schedule)
        }
        // Save's haptic (APEX README, Program screens motion: "Change schedule’s Save is a success haptic").
        .sensoryFeedback(.success, trigger: model.scheduleSaves)
    }
}

#Preview("overview.weeks") {
    RootScreen(model: DesignedState.overviewWeeks.appModel())
}

#Preview("overview.progression") {
    RootScreen(model: DesignedState.overviewProgression.appModel())
}

#Preview("overview.lift") {
    RootScreen(model: DesignedState.overviewLift.appModel())
}

#Preview("overview.block") {
    RootScreen(model: DesignedState.overviewBlock.appModel())
}

#Preview("overview.accessories") {
    RootScreen(model: DesignedState.overviewAccessories.appModel())
}

#Preview("overview.paused") {
    RootScreen(model: DesignedState.overviewPaused.appModel())
}

#Preview("overview.schedule") {
    RootScreen(model: DesignedState.overviewSchedule.appModel())
}
