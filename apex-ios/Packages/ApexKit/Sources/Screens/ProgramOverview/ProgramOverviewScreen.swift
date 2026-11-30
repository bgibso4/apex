import ScreenModels
import SwiftUI
import TestSupport

/// The overview of the program the app is on: where its run stands, its weeks or its progression, and ••• at the
/// top right. Design: APEX README, "Lists, search, filters" › Program overview; overview-decisions, turns 1 to 11.
/// The menu holds Browse programs alone until the program's actions are built (Change schedule, Pause program, End
/// program: turns 14 to 22).
struct ProgramOverviewScreen: View {
    let model: ProgramOverviewModel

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
                    Button("Browse programs", action: model.browsePrograms)
                }
                .tint(Tokens.Color.text)
            }
        }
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
