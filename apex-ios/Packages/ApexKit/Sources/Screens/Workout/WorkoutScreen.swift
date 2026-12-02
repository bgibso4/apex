import Core
import ScreenModels
import SwiftUI
import TestSupport

/// The Workout tab at rest: its title and the line under it, then this week's day card (the strip, and the day
/// picked on it) over that day's session laid out. With no day to show, the one card Home shows for it: No Active
/// Program, the paused card, or Up next.
/// Design: design/export/app/workout.dc.html; workout-decisions, "Workout tab at rest: where it stands"; turns 22
/// and 23 for the title (28/800 on its own row, small and centred in the bar once scrolled).
struct WorkoutScreen: View {
    @Bindable var model: WorkoutModel

    /// The side the picked day's content comes in from: the side of the week it lies on.
    @State private var arrivalEdge = HorizontalEdge.trailing
    /// Every pick on the strip, the day already picked included: each puts the page back at its top.
    @State private var picks = 0
    /// Delete workout, chosen in the done card's menu: the system's dialog asks first.
    @State private var isAskingToDelete = false
    /// Today, drawn as not yet done for a moment after Done on Workout complete, then ticked as he watches
    /// (motion-decisions w20, A, Locked).
    @State private var holdsToday = false
    /// Today's circle pops as it turns done, for that moment only.
    @State private var popsToday = false

    private static let title = "Workout"

    private enum Metric {
        /// From the line under the title to the first card. The demo's line is a 17 pt box, then 6 (`margin-bottom`)
        /// and its column's 10 (`gap`): 16 under the box, about 17 under the app's 13 pt line, which is shorter.
        static let headerToCard: CGFloat = 17
        static let stripToHairline: CGFloat = 12
        static let hairlineToDay: CGFloat = 14
        /// The demo pads the day card 16 at its foot, more than a card's own padding (`padding:14px 16px 16px`).
        static let dayCard = EdgeInsets.card(bottom: 16)
        static let textToButton: CGFloat = 16
        /// Between View session and the done card's ••• (no mock draws the menu: the gap of the set columns).
        static let buttonGap: CGFloat = 12
        /// The demo's room above and under a rest day's three lines (`padding:8px 0 4px`).
        static let restTop: CGFloat = 8
        static let restBottom: CGFloat = 4
    }

    var body: some View {
        NavigationStack {
            if let live = model.live {
                // While a workout runs, the tab is the workout (workout-notes, "The live workout").
                LiveWorkoutView(model: live)
                    .background { ScreenField() }
            } else if let complete = model.complete {
                WorkoutCompleteView(complete: complete, done: done)
                    .background { ScreenField() }
            } else {
                atRest
            }
        }
        .failureAlert(model.failureTitle, failure: $model.failure)
    }

    /// Done on Workout complete: the tab comes back with today as it was, and today's circle fills moss and its
    /// check pops about 750 ms after the tap (w20). Held before the tab is drawn, so it never shows done first.
    private func done() {
        holdsToday = true
        popsToday = true
        model.done()
        Task {
            // try? : the sleep throws only when its task is cancelled, and the tick is then due at once.
            try? await Task.sleep(for: .seconds(Tokens.Motion.Duration.todayTickDelay))
            // The circle fills moss over the quick fade (README, "Workout flow": "the ring fills moss (180ms)").
            withAnimation(Tokens.Motion.quick) { holdsToday = false }
            let pop = Tokens.Motion.Duration.tickPopRise + Tokens.Motion.Duration.tickPopSettle
            // try? : as above; the pop is then left at once, drawn at its size.
            try? await Task.sleep(for: .seconds(pop))
            popsToday = false
        }
    }

    private var atRest: some View {
        Group {
            TabPage(subheader: subheader, returnsToTop: picks) {
                Text(Self.title)
                    .font(Tokens.Typography.tabTitle)
                    .foregroundStyle(Tokens.Color.text)
            } small: {
                Text(Self.title)
                    .font(Tokens.Typography.screenTitle)
                    .foregroundStyle(Tokens.Color.text)
            } content: {
                switch model.content {
                case .loaded(let content): page(content)
                case .failed(let failure):
                    StorageFailedView(failure: failure)
                        .padding(.top, Tokens.Spacing.cardGap)
                }
            }
            .background { ScreenField() }
            .onAppear { model.appeared() }
            .toolbar {
                // The same round glass button as Home's gear (Ben, 2026-12-01: "top right of the workout home page
                // should have it too since there is nothing up there right now"). No mock draws it.
                ToolbarItem(placement: .topBarTrailing) {
                    Button("History", systemImage: "clock.arrow.circlepath", action: model.openHistory)
                        .tint(Tokens.Color.text)
                }
            }
            .navigationDestination(item: $model.history) { history in
                HistoryScreen(model: history)
            }
        }
    }

    /// The done card's •••, holding Delete workout. A stopgap (Ben, 2026-12-01: "we only need this temporarily
    /// until we have session detail"): it moves to Session detail's ••• (segment 9) and leaves the done card then.
    /// No mock draws it here.
    private var deleteMenu: some View {
        Menu {
            Button("Delete Workout", systemImage: "trash", role: .destructive) { isAskingToDelete = true }
        } label: {
            Image(systemName: "ellipsis")
        }
        .menuStyle(.button)
        .buttonStyle(.tonal)
        .frame(width: Tokens.Size.buttonTonal)
        .accessibilityIdentifier("workout.done.more")
        .confirmationDialog("Delete workout?", isPresented: $isAskingToDelete, titleVisibility: .visible) {
            Button("Delete Workout", role: .destructive, action: model.deleteShownWorkout)
        } message: {
            Text("Everything logged in it will be removed.")
        }
    }

    /// The line under the title, where the run is. Nil with no program, and when the read failed.
    private var subheader: String? {
        if case .loaded(let content) = model.content { content.subheader } else { nil }
    }

    @ViewBuilder
    private func page(_ content: WorkoutContent) -> some View {
        switch content.body {
        case .card(let card, let action):
            // Where Home draws the same card, and as Home pads it: switching tabs moves nothing (Ben, 2026-12-01:
            // design/README.md, "Decided by Ben"). The Workout demo's 17 above and 20 at the top are not taken.
            ActionCardView(card: card, primary: { model.act(action) })
                .padding(.top, Tokens.Spacing.cardGap)
        case .week(let week):
            self.week(week)
                .padding(.top, Metric.headerToCard)
        }
    }

    /// The day card, and under it the picked day's session laid out. What changes with the day comes in from the
    /// side it lies on (the demo's `dayIn`).
    private func week(_ week: WorkoutWeek) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Card(padding: Metric.dayCard) {
                VStack(alignment: .leading, spacing: 0) {
                    WeekStrip(
                        days: week.strip,
                        picked: week.picked,
                        holdsToday: holdsToday,
                        popsToday: popsToday
                    ) { day in
                        arrivalEdge = day > week.picked ? .trailing : .leading
                        picks += 1
                        model.pick(day)
                    }
                    Hairline()
                        .padding(.top, Metric.stripToHairline)
                        .padding(.bottom, Metric.hairlineToDay)
                    day(week.card)
                        .slidesIn(from: arrivalEdge, on: week.picked)
                }
            }
            // For the journey: the card is there whatever the day makes it.
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("workout.day")
            // One view that stays, whatever the day: lists put in after a rest day would have no change to answer
            // and would not slide (as `fadesIn` on Home's top card).
            VStack(spacing: 0) {
                if let plan = week.plan {
                    SessionPlanView(plan: plan)
                        .padding(.top, Tokens.Spacing.sectionGap)
                }
            }
            .slidesIn(from: arrivalEdge, on: week.picked)
        }
    }

    /// The day's own part of the card: a session with the button its state asks for, or the quiet rest day.
    @ViewBuilder
    private func day(_ card: WorkoutDayCard) -> some View {
        switch card {
        case .session(let session, let action):
            VStack(alignment: .leading, spacing: Metric.textToButton) {
                CardHeading(eyebrow: session.eyebrow, title: session.title, line: session.line)
                switch action {
                case .start: Button(action.title, action: model.start).buttonStyle(.primary)
                case .doToday: Button(action.title, action: model.start).buttonStyle(.tonal)
                }
            }
        case .done(let session):
            VStack(alignment: .leading, spacing: Metric.textToButton) {
                CardHeading(eyebrow: session.eyebrow, title: session.title, line: session.line)
                HStack(spacing: Metric.buttonGap) {
                    // As the demo draws it, and inert until Session detail (segment 9) exists (Ben, issue 152).
                    Button("View session") {}.buttonStyle(.tonal)
                    deleteMenu
                }
            }
        case .rest(let rest):
            RestDayText(card: rest, belowLine: Metric.restBottom)
                .padding(.top, Metric.restTop)
        }
    }
}

#Preview("workout.today") {
    RootScreen(model: DesignedState.workoutToday.appModel())
}

#Preview("workout.otherDay") {
    RootScreen(model: DesignedState.workoutOtherDay.appModel())
}

#Preview("workout.restDay") {
    RootScreen(model: DesignedState.workoutRestDay.appModel())
}

#Preview("workout.noProgram") {
    RootScreen(model: DesignedState.workoutNoProgram.appModel())
}
