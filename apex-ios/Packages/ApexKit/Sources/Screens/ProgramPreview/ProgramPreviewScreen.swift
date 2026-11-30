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
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StartBar(start: model.start)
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
        .alert(model.failureTitle, isPresented: Binding(holding: $model.failure), presenting: model.failure) { _ in
            Button("OK", role: .cancel) {}
        } message: { failure in
            Text(failure.reason)
        }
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
