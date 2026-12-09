import ScreenModels
import SwiftUI

/// The app's root: the system tab bar over one screen per tab.
public struct RootScreen: View {
    @Bindable private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        @Bindable var home = model.home
        TabView(selection: $model.selectedTab) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Tab(tab.title, systemImage: tab.symbol, value: tab) {
                    screen(for: tab)
                }
            }
        }
        .tint(Tokens.Color.accent)
        .keyboardDismissal()
        // The Run tab's sheets, over any tab: History's run row opens a run where he is (runs-everywhere, task 6).
        .runSheets(model.run)
        // A Resume that could not be written is said wherever he is: Home's paused card and the Workout tab's both
        // resume through Home's model.
        .failureAlert(home.failureTitle, failure: $home.failure)
        // An app left open shows what it read before: the week it is in may have changed overnight.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.refresh() }
        }
        #if DEBUG
            .labSheet(model.lab)
        #endif
        // The Program review covers the whole app, the tab bar too, from the last session's Done until ✕ or View
        // program summary (3c): a layer, not a presentation (plan 2026-12-03-program-review).
        .overlay {
            if let review = model.review {
                ProgramReviewScreen(model: review)
                    // In through the last session's Done once Workout complete has started to fade (r1), taking
                    // no touch until it has come in (`arrivingLayer`); out over what it leaves for (r5), which takes
                    // his touches from the start (`leavingLayer`).
                    .transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .arrivingLayer).animation(
                                Tokens.Motion.reviewGroundIn.delay(Tokens.Motion.Duration.reviewGroundDelay)),
                            removal: .opacity.animation(Tokens.Motion.revealFadeIn).combined(with: .leavingLayer)
                        ))
            }
        }
        // Welcome back covers the whole app before Home is used (Ben's pick B5): a page, opaque, until Restore or
        // Start fresh. While an empty APEX looks for a copy, the launch's own ground covers Home (issue 428), and
        // stays under Welcome back as it fades in, so Home never shows through: Welcome back is the first thing seen.
        .overlay {
            if model.lookingForCopy != nil || model.welcome != nil {
                Tokens.Color.fieldBase.ignoresSafeArea()
            }
            if let welcome = model.welcome {
                WelcomeBackScreen(model: welcome)
                    .transition(.opacity.animation(Tokens.Motion.revealFadeIn))
            }
        }
    }

    @ViewBuilder private func screen(for tab: AppTab) -> some View {
        switch tab {
        case .home: HomeScreen(model: model.home)
        case .workout: WorkoutScreen(model: model.workout)
        case .progress: ProgressScreen(model: model.progress)
        case .run: RunScreen(model: model.run)
        }
    }
}

extension AppTab {
    /// Design: APEX README, Liquid Glass, "Tab bar": a filled symbol over the title.
    fileprivate var symbol: String {
        switch self {
        case .home: "house.fill"
        case .workout: "dumbbell.fill"
        case .progress: "chart.line.uptrend.xyaxis"
        case .run: "figure.run"
        }
    }
}
