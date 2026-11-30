import ScreenModels
import SwiftUI
import TestSupport

/// The overview of the program the app is on: where its run stands, its weeks or its progression, and ••• at the
/// top right. Design: APEX README, "Lists, search, filters" › Program overview and Program actions;
/// overview-decisions, turns 1 to 15. The menu holds End program, and Browse programs in a group of its own;
/// Change schedule and Pause program join End program when they are built (turns 16 to 22).
struct ProgramOverviewScreen: View {
    @Bindable var model: ProgramOverviewModel

    var body: some View {
        ProgramPage(title: model.title, content: model.content) {
            OverviewTopCard(card: model.card)
        }
        .background { ScreenField() }
        .onAppear { model.refresh() }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // Apple's own menu, never a drawn one (APEX README, Forms and editing).
                Menu("More", systemImage: "ellipsis") {
                    Section {
                        Button("End program", action: model.askToEnd)
                    }
                    Section {
                        Button("Browse programs", action: model.browsePrograms)
                    }
                }
                .tint(Tokens.Color.text)
                // Apple's confirmation dialog, with the title shown and a red button (overview-decisions 17a, 17c).
                // On the menu's button, because iOS 27 draws the dialog as a bubble pointing at what it is
                // attached to, and closes it on a tap outside: there is no Cancel to draw.
                .confirmationDialog(
                    model.endQuestion?.title ?? "",
                    isPresented: Binding(holding: $model.endQuestion),
                    titleVisibility: .visible,
                    presenting: model.endQuestion
                ) { question in
                    Button(question.confirm, role: .destructive, action: model.confirmEnd)
                    Button("Cancel", role: .cancel) {}
                } message: { question in
                    Text(question.message)
                }
            }
        }
        .failureAlert(model.failureTitle, failure: $model.failure)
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
