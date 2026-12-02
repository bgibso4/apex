import ScreenModels
import SwiftUI
import TestSupport

/// The Home tab. Design: home-decisions (the Locked table; turn 37c for the header, turn 34 for the cards' order:
/// Today, Recovery, This week, Program; Check-in is a later segment's). Its cards rise in when it arrives (turn
/// 30).
struct HomeScreen: View {
    @Bindable var model: HomeModel

    var body: some View {
        NavigationStack(path: $model.path) {
            // Home arrives as one: a card put on it later (a program started, a read that works again) is in
            // place at once, and only the top card answers a change of state, with its fade.
            Arrives { hasArrived in
                page(of: model.program, hasArrived: hasArrived)
            }
            .background { ScreenField() }
            .onAppear { model.refresh() }
            .navigationDestination(for: HomeDestination.self) { destination in
                switch destination {
                case .programs: ProgramsScreen(model: model.programs, open: model.open(program:))
                case .preview(let preview): ProgramPreviewScreen(model: preview)
                case .overview(let overview): ProgramOverviewScreen(model: overview)
                case .session(let preview): SessionPreviewScreen(preview: preview)
                case .calendar(let calendar): CalendarScreen(model: calendar)
                case .history(let history): HistoryScreen(model: history)
                case .sessionDetail(let detail): SessionDetailScreen(model: detail)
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
    /// Recovery, This week, Program. With no program active, No Active Program and Recovery, then, once a program
    /// has ended, This week and the ended program's card.
    private func page(of program: Loaded<HomeProgram>, hasArrived: Bool) -> some View {
        TabPage(subheader: subheader(of: program), hasArrived: hasArrived) {
            Wordmark()
                #if DEBUG
                    .opensLab()
                #endif
        } small: {
            Wordmark(place: .bar)
        } content: {
            VStack(alignment: .leading, spacing: Tokens.Spacing.cardGap) {
                topCard(of: program)
                    .fadesIn(on: model.topCard)
                    .rises(order: 1, when: hasArrived)
                // Under Today, in every state of Home (home-decisions turn 34; Locked: "Identical 6a in every Home
                // state"). Left out when there is no number to show.
                if let recovery = model.recovery {
                    RecoveryCardView(card: recovery)
                        .rises(order: 2, when: hasArrived)
                }
                switch program {
                case .loaded(.active(let home)):
                    thisWeek(home.week, hasArrived: hasArrived)
                    Button(action: model.openOverview) {
                        HomeProgramCard(card: home.card, note: home.programNote)
                    }
                    .buttonStyle(.cardPress)
                    .accessibilityIdentifier("home.program")
                    .rises(order: 4, when: hasArrived)
                case .loaded(.ended(let ended)):
                    thisWeek(ended.week, hasArrived: hasArrived)
                    // Its tap opens the Program summary (segment 15), not built: until then it is no button, so
                    // nothing looks tappable that does nothing.
                    HomeProgramCard(card: ended.card, note: ended.note)
                        // For the journeys.
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("home.endedProgram")
                        .rises(order: 4, when: hasArrived)
                case .loaded(.none), .failed:
                    EmptyView()
                }
            }
            .padding(.top, Tokens.Spacing.cardGap)
        }
    }

    /// This week: opens Calendar (turn 35a).
    private func thisWeek(_ days: [WeekStripDay], hasArrived: Bool) -> some View {
        Button(action: model.openCalendar) {
            ThisWeekCard(days: days)
        }
        .buttonStyle(.cardPress)
        .accessibilityIdentifier("home.thisWeek")
        .rises(order: 3, when: hasArrived)
    }

    /// The line under the wordmark, where the run is. Nil with no program active.
    private func subheader(of program: Loaded<HomeProgram>) -> String? {
        if case .loaded(.active(let home)) = program { home.subheader } else { nil }
    }

    /// The card on top: Today with a program active (under the celebration card once the run is finished), No
    /// Active Program with none, or the failure of the read that would say which. One view whatever it shows, so it
    /// fades in when the program's state changes.
    @ViewBuilder
    private func topCard(of program: Loaded<HomeProgram>) -> some View {
        switch program {
        case .loaded(.active(let home)):
            VStack(spacing: Tokens.Spacing.cardGap) {
                // Above Up next once the run is past its last week (13f). No button until the Program summary
                // (segment 15) is built: nothing looks tappable that does nothing.
                if let celebration = home.celebration {
                    ProgramCompleteView(card: celebration)
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("home.programComplete")
                }
                today(home.today)
                    // For the journeys: the card is there whatever the day makes it.
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("home.today")
            }
        case .loaded(let none):
            ActionCardView(card: .noProgram(eyebrow: none.endedLine), primary: model.openPrograms)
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
        case .resume(let card):
            ResumeCardView(card: card) { model.primary(of: today) }
        case .evening(let card):
            // The whole card opens the workout (13c): pressed in as Home's other cards that open something.
            Button {
                model.primary(of: today)
            } label: {
                EveningCardView(card: card)
            }
            .buttonStyle(.cardPress)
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
