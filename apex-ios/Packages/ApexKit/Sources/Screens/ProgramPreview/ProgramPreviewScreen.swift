import ScreenModels
import SwiftUI
import TestSupport

/// A program's preview: what it is, its weeks, and Start program pinned above the tab bar.
/// Design: APEX README, "Lists, search, filters" › Program preview; overview-decisions, turns 11 to 13. The
/// Weeks | Progression switch, Progression and the large title come with the next segment.
struct ProgramPreviewScreen: View {
    @Bindable var model: ProgramPreviewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
                PreviewTopCard(model: model)
                ForEach(model.blocks) { block in
                    PreviewBlockCard(block: block, openWeeks: model.openWeeks, toggle: model.toggle(week:))
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
            .padding(.top, Tokens.Spacing.contentTop)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StartBar(start: model.start)
        }
        .background { ScreenField() }
        .navigationTitle(model.title)
        .navigationBarTitleDisplayMode(.inline)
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
