import ScreenModels
import SwiftUI
import TestSupport

/// A program's preview: what it is, its weeks or its progression, and Start program pinned above the tab bar.
/// Design: APEX README, "Lists, search, filters" › Program preview; overview-decisions, turns 11 to 13.
struct ProgramPreviewScreen: View {
    @Bindable var model: ProgramPreviewModel

    var body: some View {
        ProgramPage(title: model.title, content: model.content) {
            PreviewTopCard(model: model)
        }
        .pinnedFoot {
            Button("Start program", action: model.start)
                .buttonStyle(.primary)
        }
        .background { ScreenField() }
        // Apple's own alerts, never a drawn one (APEX README, Forms and editing).
        .alert(
            model.question?.title ?? "", isPresented: Binding(holding: $model.question), presenting: model.question
        ) { question in
            Button(question.confirm, action: model.confirmStart)
            Button("Cancel", role: .cancel) {}
        } message: { question in
            Text(question.message)
        }
        .failureAlert(model.failureTitle, failure: $model.failure)
        // Each main lift with no est. 1RM, one after another, before the program starts (e4a).
        .sheet(item: $model.asking) { SetMaxSheet(model: $0) }
    }
}

#Preview("preview.weeks") {
    RootScreen(model: DesignedState.previewWeeks.appModel())
}

#Preview("preview.progression") {
    RootScreen(model: DesignedState.previewProgression.appModel())
}

#Preview("preview.lift") {
    RootScreen(model: DesignedState.previewLift.appModel())
}

#Preview("preview.block") {
    RootScreen(model: DesignedState.previewBlock.appModel())
}
