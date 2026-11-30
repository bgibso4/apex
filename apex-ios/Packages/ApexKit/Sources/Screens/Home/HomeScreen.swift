import ScreenModels
import SwiftUI
import TestSupport

/// The Home tab. Design: home-decisions (the Locked table; turn 37c for the header).
struct HomeScreen: View {
    @Bindable var model: HomeModel

    var body: some View {
        NavigationStack(path: $model.path) {
            ScrollView {
                VStack(alignment: .leading, spacing: Tokens.Spacing.cardGap) {
                    Wordmark()
                        #if DEBUG
                            .opensLab()
                        #endif
                    program
                        .fadesIn(on: model.topCard)
                }
                .padding(.horizontal, Tokens.Spacing.screenPadding)
            }
            .background { ScreenField() }
            .onAppear { model.refresh() }
            .navigationDestination(for: HomeDestination.self) { destination in
                switch destination {
                case .programs: ProgramsScreen(model: model.programs, open: model.open(program:))
                case .preview(let preview): ProgramPreviewScreen(model: preview)
                case .overview(let overview): ProgramOverviewScreen(model: overview)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape") {
                        // Opens Settings: wired when Settings is designed.
                    }
                    .tint(Tokens.Color.text)
                }
            }
        }
    }
}

extension HomeScreen {
    /// The program the app is on, in the place Home's own program cards will take. Until they exist it is the
    /// program's Programs card. It opens the program's overview (APEX README, Program overview: "a pushed screen
    /// from Home's program card").
    @ViewBuilder private var program: some View {
        switch model.program {
        case .loaded(.none(let eyebrow)):
            NoProgramCard(eyebrow: eyebrow, chooseProgram: model.openPrograms)
        case .loaded(.active(let home)):
            Button(action: model.openOverview) {
                ProgramCardView(card: home.card)
            }
            .buttonStyle(.cardPress)
            .accessibilityIdentifier("home.program")
        case .failed(let failure):
            StorageFailedView(failure: failure)
        }
    }
}

#Preview("home.noProgram") {
    RootScreen(model: DesignedState.homeNoProgram.appModel())
}
