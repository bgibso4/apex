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
    let model: WorkoutModel

    /// The side the picked day's content comes in from: the side of the week it lies on.
    @State private var arrivalEdge = HorizontalEdge.trailing

    private static let title = "Workout"

    private enum Metric {
        /// The title's row, as tall as Home's wordmark's (workout-decisions 22a: "at Home's heights").
        static let titleRow: CGFloat = 52
        static let stripToHairline: CGFloat = 12
        static let hairlineToDay: CGFloat = 14
        /// The demo pads the day card 16 at its foot, more than a card's own padding.
        static let belowDay: CGFloat = 16 - Tokens.Spacing.cardPaddingVertical
        static let textToButton: CGFloat = 16
        /// The demo's room above and under a rest day's three lines (`padding:8px 0 4px`).
        static let restTop: CGFloat = 8
        static let restBottom: CGFloat = 4
    }

    var body: some View {
        NavigationStack {
            TabPage {
                Text(Self.title)
                    .font(Tokens.Typography.tabTitle)
                    .foregroundStyle(Tokens.Color.text)
                    .frame(height: Metric.titleRow)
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
        }
    }

    private func page(_ content: WorkoutContent) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let subheader = content.subheader {
                TabSubheader(text: subheader)
            }
            Group {
                switch content.body {
                case .card(let card, let action):
                    ActionCardView(card: card) { model.act(action) }
                case .week(let week):
                    self.week(week)
                }
            }
            .padding(.top, Tokens.Spacing.cardGap)
        }
    }

    /// The day card, and under it the picked day's session laid out. What changes with the day comes in from the
    /// side it lies on (the demo's `dayIn`).
    private func week(_ week: WorkoutWeek) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Card {
                VStack(alignment: .leading, spacing: 0) {
                    WeekStrip(days: week.strip, picked: week.picked) { day in
                        arrivalEdge = day > week.picked ? .trailing : .leading
                        model.pick(day)
                    }
                    Hairline()
                        .padding(.top, Metric.stripToHairline)
                        .padding(.bottom, Metric.hairlineToDay)
                    day(week.card)
                        .slidesIn(from: arrivalEdge, on: week.picked)
                }
                .padding(.bottom, Metric.belowDay)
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
        case .rest(let rest):
            RestDayText(card: rest, hairline: Tokens.Color.border, belowLine: Metric.restBottom)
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
