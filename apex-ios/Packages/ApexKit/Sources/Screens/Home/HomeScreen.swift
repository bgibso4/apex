import ScreenModels
import SwiftUI
import TestSupport

/// The Home tab. Design: home-decisions (the Locked table; turn 37c for the header, turn 34 for the cards' order:
/// Today, This week, Program; Check-in and Recovery are later segments'). Its cards rise in when it arrives (turn
/// 30).
struct HomeScreen: View {
    @Bindable var model: HomeModel

    /// The demo's gap between the wordmark's row and the line under it (design/export/app/home.dc.html).
    private static let wordmarkToSubheader: CGFloat = 2

    var body: some View {
        NavigationStack(path: $model.path) {
            TabPage {
                Wordmark()
                    #if DEBUG
                        .opensLab()
                    #endif
                    .risesIn(order: 0)
            } small: {
                Wordmark(place: .bar)
            } content: {
                VStack(alignment: .leading, spacing: 0) {
                    subheader
                        .risesIn(order: 0)
                    cards
                        .padding(.top, Tokens.Spacing.cardGap)
                }
            }
            .background { ScreenField() }
            .onAppear { model.refresh() }
            .failureAlert(model.failureTitle, failure: $model.failure)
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
    /// Under the wordmark, with a program active, where its run is: "Pillars · Week 3 of 11 · Hypertrophy". It sits
    /// closer to the wordmark than a card does.
    @ViewBuilder private var subheader: some View {
        if case .loaded(.active(let home)) = model.program {
            Text(home.subheader)
                .font(Tokens.Typography.value)
                .foregroundStyle(Tokens.Color.textSecondary)
                .lineLimit(1)
                .padding(.top, Self.wordmarkToSubheader)
        }
    }

    /// Home's cards in their order (home-decisions turn 34): Today, This week, Program. With no program active,
    /// the one card.
    private var cards: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.cardGap) {
            topCard
                .fadesIn(on: model.topCard)
                .risesIn(order: 1)
            if case .loaded(.active(let home)) = model.program {
                ThisWeekCard(days: home.week)
                    .risesIn(order: 2)
                Button(action: model.openOverview) {
                    HomeProgramCard(card: home.card)
                }
                .buttonStyle(.cardPress)
                .accessibilityIdentifier("home.program")
                .risesIn(order: 3)
            }
        }
    }

    /// The card on top: Today with a program active, No Active Program with none, or the failure of the read that
    /// would say which. One view whatever it shows, so it fades in when the program's state changes.
    @ViewBuilder private var topCard: some View {
        switch model.program {
        case .loaded(.none(let eyebrow)):
            ActionCardView(card: .noProgram(eyebrow: eyebrow), primary: model.openPrograms)
        case .loaded(.active(let home)):
            today(home.today)
                // For the journeys: the card is there whatever the day makes it.
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("home.today")
        case .failed(let failure):
            StorageFailedView(failure: failure)
        }
    }

    /// Today with a program active. Start Workout and Preview session both open the Workout tab; "Log a workout
    /// without a program", under Resume program, is not designed yet and opens nothing.
    @ViewBuilder
    private func today(_ card: TodayCard) -> some View {
        switch card {
        case .workout(let card):
            ActionCardView(card: card, primary: model.openWorkout, secondary: model.openWorkout)
        case .rest(let card):
            RestDayCardView(card: card)
        case .paused(let card):
            ActionCardView(card: card, primary: model.resume)
        case .upNext(let card):
            ActionCardView(card: card, primary: model.openPrograms)
        }
    }
}

#Preview("home.workoutDay") {
    RootScreen(model: DesignedState.homeWorkoutDay.appModel())
}

#Preview("home.noProgram") {
    RootScreen(model: DesignedState.homeNoProgram.appModel())
}

#Preview("home.paused") {
    RootScreen(model: DesignedState.homePaused.appModel())
}
