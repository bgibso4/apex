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
            // Home arrives as one: a card put on it later (a program started, a read that works again) is in
            // place at once, and only the top card answers a change of state, with its fade.
            Arrives { hasArrived in
                page(of: model.program, hasArrived: hasArrived)
            }
            .background { ScreenField() }
            .onAppear { model.refresh() }
            .failureAlert(model.failureTitle, failure: $model.failure)
            .navigationDestination(for: HomeDestination.self) { destination in
                switch destination {
                case .programs: ProgramsScreen(model: model.programs, open: model.open(program:))
                case .preview(let preview): ProgramPreviewScreen(model: preview)
                case .overview(let overview): ProgramOverviewScreen(model: overview)
                case .session(let preview): SessionPreviewScreen(preview: preview)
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
    /// The page: the wordmark, the line under it, then the cards in their order (home-decisions turn 34): Today,
    /// This week, Program. With no program active, the one card.
    private func page(of program: Loaded<HomeProgram>, hasArrived: Bool) -> some View {
        TabPage {
            Wordmark()
                #if DEBUG
                    .opensLab()
                #endif
                .rises(order: 0, when: hasArrived)
        } small: {
            Wordmark(place: .bar)
        } content: {
            VStack(alignment: .leading, spacing: 0) {
                if case .loaded(.active(let home)) = program {
                    // Where the run is: "Pillars · Week 3 of 11 · Hypertrophy". Closer to the wordmark than a card.
                    Text(home.subheader)
                        .font(Tokens.Typography.value)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .lineLimit(1)
                        .padding(.top, Self.wordmarkToSubheader)
                        .rises(order: 0, when: hasArrived)
                }
                VStack(alignment: .leading, spacing: Tokens.Spacing.cardGap) {
                    topCard(of: program)
                        .fadesIn(on: model.topCard)
                        .rises(order: 1, when: hasArrived)
                    if case .loaded(.active(let home)) = program {
                        ThisWeekCard(days: home.week)
                            .rises(order: 2, when: hasArrived)
                        Button(action: model.openOverview) {
                            HomeProgramCard(card: home.card)
                        }
                        .buttonStyle(.cardPress)
                        .accessibilityIdentifier("home.program")
                        .rises(order: 3, when: hasArrived)
                    }
                }
                .padding(.top, Tokens.Spacing.cardGap)
            }
        }
    }

    /// The card on top: Today with a program active, No Active Program with none, or the failure of the read that
    /// would say which. One view whatever it shows, so it fades in when the program's state changes.
    @ViewBuilder
    private func topCard(of program: Loaded<HomeProgram>) -> some View {
        switch program {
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

    /// Today with a program active: the calm rest day, or the card with a button. What its buttons do is the
    /// model's to say (`HomeModel.primary(of:)`).
    @ViewBuilder
    private func today(_ today: TodayCard) -> some View {
        switch today {
        case .rest(let card):
            RestDayCardView(card: card)
        case .workout(let card), .paused(let card), .upNext(let card):
            ActionCardView(card: card) {
                model.primary(of: today)
            } secondary: {
                model.secondary(of: today)
            }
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
