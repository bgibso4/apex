import ScreenModels
import SwiftUI
import TestSupport

/// A program's preview: what it is, its weeks or its progression, and Start program pinned above the tab bar.
/// Design: APEX README, "Lists, search, filters" › Program preview; overview-decisions, turns 11 to 13. The large
/// title comes with the next segment.
struct ProgramPreviewScreen: View {
    @Bindable var model: ProgramPreviewModel
    /// The side the tab's content comes in from: the side moved toward.
    @State private var arrivalEdge = HorizontalEdge.trailing

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
                VStack(spacing: Tokens.Spacing.cardGap) {
                    PreviewTopCard(model: model)
                    SegmentSwitch(segments: PreviewTab.allCases.map { ($0.title, $0) }, selection: tab)
                }
                VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
                    switch model.tab {
                    case .weeks:
                        ForEach(model.blocks) { block in
                            PreviewBlockCard(block: block, openWeeks: model.openWeeks, toggle: model.toggle(week:))
                        }
                    case .progression:
                        PreviewProgressionView(model: model)
                    }
                }
                .slidesIn(from: arrivalEdge, on: model.tab)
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
        .sheet(item: $model.sheet) { sheet in
            switch sheet {
            case .lift(let plan): LiftSheet(plan: plan)
            case .block(let plan): BlockSheet(plan: plan)
            }
        }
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

extension ProgramPreviewScreen {
    /// The switch's choice. The new tab's content comes in from the side it sits on.
    private var tab: Binding<PreviewTab> {
        Binding(
            get: { model.tab },
            set: { chosen in
                arrivalEdge = chosen > model.tab ? .trailing : .leading
                model.tab = chosen
            }
        )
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
