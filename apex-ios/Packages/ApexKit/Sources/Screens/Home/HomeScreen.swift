import ScreenModels
import SwiftUI
import TestSupport

/// The Home tab. Design: home-decisions (the Locked table; turn 37c for the header, turn 34 for the cards' order:
/// Check-in, Today, Recovery, This week, Program). Its cards rise in when it arrives (turn 30), and the check-in,
/// when one is due, arrives last, its place opening above Today.
struct HomeScreen: View {
    @Bindable var model: HomeModel
    /// Whether Home's arrival has begun: only a check-in there as Home arrives waits for the cards to rise; one that
    /// comes due on a later read opens at once.
    @State private var arrivalBegan = false

    var body: some View {
        NavigationStack(path: $model.path) {
            // Home arrives as one: a card put on it later (a program started, a read that works again) is in
            // place at once, and only the top card answers a change of state, with its fade.
            Arrives { hasArrived in
                page(of: model.program, hasArrived: hasArrived)
                    // After the update that starts the arrival, so that one still waits.
                    .onChange(of: hasArrived, initial: true) { _, arrived in
                        if arrived { arrivalBegan = true }
                    }
            }
            .background { ScreenField() }
            .onAppear { model.refresh() }
            .sheet(item: Bindable(model.checkIn).asking) { card in
                CheckInSheet(model: model.checkIn, card: card)
            }
            // Here, not on the sheet, which goes as it plays (APEX README, Haptics: "saving the check-in").
            .sensoryFeedback(.success, trigger: model.checkIn.saves)
            .navigationDestination(for: HomeDestination.self) { destination in
                switch destination {
                case .programs:
                    ProgramsScreen(
                        model: model.programs, open: model.open(program:), openPastPrograms: model.openPastPrograms)
                case .preview(let preview): ProgramPreviewScreen(model: preview)
                case .overview(let overview): ProgramOverviewScreen(model: overview)
                case .session(let preview): SessionPreviewScreen(preview: preview)
                case .calendar(let calendar): CalendarScreen(model: calendar)
                case .history(let history): HistoryScreen(model: history)
                case .pastPrograms(let past): PastProgramsScreen(model: past)
                case .sessionDetail(let detail): SessionDetailScreen(model: detail)
                case .summary(let summary): ProgramSummaryScreen(model: summary)
                case .settings(let settings): SettingsScreen(model: settings)
                case .bringOverReport(let report): BringOverReportScreen(report: report)
                case .backup(let backup): BackupScreen(model: backup)
                case .backupCopy(let copy): BackupCopyScreen(model: copy)
                case .exercise(let detail, let subpage): ExerciseDetailPages(model: detail, subpage: subpage)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape") {
                        model.openSettings()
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
            VStack(alignment: .leading, spacing: 0) {
                checkIn(hasArrived: hasArrived, lastRise: lastRise(of: program))
                cards(of: program, hasArrived: hasArrived)
            }
            .padding(.top, Tokens.Spacing.cardGap)
        }
    }

    /// The check-in, above Today in every state of Home (turn 34), while one is due. As Home arrives its place opens
    /// after the last card has risen (the Home demo: `last + 480 + 200` ms after the first rise), at once when it
    /// comes due later; it opens over 440 ms and its dot pulses once when it has (motion-decisions, Home: turns 30
    /// and 31). A Save collapses it over 320 ms once the sheet has gone (260 ms). A new check-in is a new card, and
    /// pulses again. With the app's animations off it is in place.
    private func checkIn(hasArrived: Bool, lastRise: Int) -> some View {
        let card: CheckInCard? = if case .loaded(let card?) = model.checkIn.card { card } else { nil }
        let opens =
            arrivalBegan
            ? 0 : Double(lastRise) * Tokens.Motion.Duration.riseStagger + Tokens.Motion.Duration.checkInAfterRise
        return GrowsOpen(
            item: hasArrived ? card : nil,
            opening: Tokens.Motion.checkInOpen,
            closing: Tokens.Motion.checkInCollapse,
            openDelay: opens,
            closeDelay: Tokens.Motion.Duration.checkInCollapseDelay
        ) { card in
            Button(action: model.checkIn.ask) {
                CheckInCardView(card: card, pulseDelay: opens + Tokens.Motion.Duration.checkInPulseDelay)
            }
            .buttonStyle(.cardPress)
            .accessibilityIdentifier("home.checkIn")
            .id(card.runID)
            // The gap under it is its own, so it closes with it.
            .padding(.bottom, Tokens.Spacing.cardGap)
        }
    }

    /// The order of the last card to rise in (`rises(order:when:)` below): the Program card, or with none, Recovery,
    /// or Today's place alone.
    private func lastRise(of program: Loaded<HomeProgram>) -> Int {
        switch program {
        case .loaded(.active), .loaded(.ended): Self.programRise
        case .loaded(.none), .failed: model.recovery == nil ? 1 : 2
        }
    }

    /// The Program card's order, the last of the four.
    private static let programRise = 4

    /// Today, Recovery, This week and Program, or what stands in their place.
    private func cards(of program: Loaded<HomeProgram>, hasArrived: Bool) -> some View {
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
                    HomeProgramCard(card: home.card, note: home.programNote, stats: home.stats)
                }
                .buttonStyle(.cardPress)
                .accessibilityIdentifier("home.program")
                .rises(order: Self.programRise, when: hasArrived)
            case .loaded(.ended(let ended)):
                thisWeek(ended.week, hasArrived: hasArrived)
                // Its tap opens the ended run's Program summary (summaryEnded's note: "Home's ended card opens it").
                Button(action: model.openSummary) {
                    HomeProgramCard(card: ended.card, note: ended.note, stats: ended.stats)
                }
                .buttonStyle(.cardPress)
                .accessibilityIdentifier("home.endedProgram")
                .rises(order: Self.programRise, when: hasArrived)
            case .loaded(.none), .failed:
                EmptyView()
            }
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
                // Above Up next once the run is past its last week (13f). The whole card opens the Program summary
                // (summary-decisions, inherited: 20e).
                if let celebration = home.celebration {
                    Button(action: model.openSummary) {
                        ProgramCompleteView(card: celebration)
                    }
                    .buttonStyle(.cardPress)
                    .accessibilityIdentifier("home.programComplete")
                }
                today(home.today)
                    // For the journeys: the card is there whatever the day makes it.
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("home.today")
            }
        case .loaded(let none):
            // A workout without a program, open with no program running, is resumed in this card's place.
            if let resume = model.resumeWithoutProgram {
                ResumeCardView(card: resume, now: model.programs.now, resume: model.resumeWorkout)
            } else {
                ActionCardView(
                    card: .noProgram(eyebrow: none.endedLine),
                    primary: model.openPrograms,
                    secondary: model.logWithoutProgram)
            }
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
            ResumeCardView(card: card, now: model.programs.now) { model.primary(of: today) }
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
