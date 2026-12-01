import ScreenModels
import SwiftUI
import Training

/// The Workout tab while a workout runs: the header (the program and week, the session's name, the progress bar,
/// the count and the clock), the parts as tabs, the part on show, and its one button at the foot. ••• holds Finish
/// workout and Discard workout (Add exercise and Reorder come with the later part of the segment).
/// Design: `Workout Session Demo` (design/export/app/live.dc.html); APEX README, "Workout session", "header and
/// menu", "end buttons".
struct LiveWorkoutView: View {
    @Bindable var model: LiveWorkoutModel

    private enum Metric {
        /// The demo's header: the eyebrow 10 under the bar's row, the title 4 under it, the bar 8 under that.
        static let eyebrowToTitle: CGFloat = 4
        static let titleToBar: CGFloat = 8
        static let bar: CGFloat = 3
        static let barToLine: CGFloat = 6
        static let headerToTabs: CGFloat = 14
        /// The demo's eyebrow sits 10 under the 44 pt row of •••, which the system's bar draws 54 pt tall: what
        /// is left of the demo's room under its bar.
        static let headerTop: CGFloat = 20
    }

    var body: some View {
        // Once a second: the clock and the countdown. Both read the model's clock.
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            ScrollView {
                VStack(alignment: .leading, spacing: Tokens.Spacing.cardGap) {
                    header
                    if !model.parts.isEmpty {
                        SegmentSwitch(
                            segments: model.parts.map { ($0.title, $0) },
                            selection: Binding(get: { model.part }, set: model.show)
                        )
                        .padding(.top, Metric.headerToTabs - Tokens.Spacing.cardGap)
                    }
                    part(model.part)
                    endButton
                }
                .padding(.horizontal, Tokens.Spacing.screenPadding)
                .padding(.top, Metric.headerTop)
                .padding(.bottom, Tokens.Spacing.sectionGap)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // Apple's own menu, never a drawn one (APEX README, Forms and editing).
                // The demo's glyph is white, not the accent.
                Menu("More", systemImage: "ellipsis") {
                    Section {
                        Button("Finish workout", action: model.askToFinish)
                        Button("Discard workout", role: .destructive, action: model.askToDiscard)
                    }
                }
                .tint(Tokens.Color.text)
                .confirmationDialog(
                    title, isPresented: isAsking(\.isDialog), titleVisibility: .visible, presenting: model.question
                ) { question in
                    switch question {
                    case .finish: Button("Finish Workout", action: model.confirmFinish)
                    case .discard: Button("Discard Workout", role: .destructive, action: model.confirmDiscard)
                    case .stale: EmptyView()
                    }
                } message: { question in
                    if case .discard = question { Text("Nothing you logged in it will be saved.") }
                }
            }
        }
        .alert("Resume workout?", isPresented: isAsking(\.isStale)) {
            Button("Resume", role: .cancel, action: model.resume)
            Button("Finish as it is", action: model.finishAsItIs)
            Button("Discard", role: .destructive, action: model.confirmDiscard)
        } message: {
            Text("\(model.session.name) started more than four hours ago.")
        }
        .failureAlert(model.failureTitle, failure: $model.failure)
    }

    private var title: String {
        switch model.question {
        case .finish(let left): left == 1 ? "1 exercise not logged" : "\(left) exercises not logged"
        case .discard: "Discard workout?"
        case .stale, nil: ""
        }
    }

    private func isAsking(_ kind: KeyPath<LiveWorkoutModel.Question, Bool>) -> Binding<Bool> {
        Binding(
            get: { model.question.map { $0[keyPath: kind] } ?? false },
            set: { if !$0 { model.question = nil } }
        )
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Eyebrow(text: model.eyebrow)
            Text(model.session.name)
                .font(Tokens.Typography.cardTitle)
                .tracking(Tokens.Typography.cardTitleTracking)
                .foregroundStyle(Tokens.Color.text)
                .padding(.top, Metric.eyebrowToTitle)
            ProgressBar(share: progress)
                .frame(height: Metric.bar)
                .padding(.top, Metric.titleToBar)
            Text(model.headerLine(at: model.moment))
                .font(Tokens.Typography.metricLabel)
                .foregroundStyle(Tokens.Color.textMuted)
                .padding(.top, Metric.barToLine)
        }
    }

    private var progress: Double {
        let all = model.workout.exercises.count
        return all == 0 ? 0 : Double(model.workout.finishedCount) / Double(all)
    }

    @ViewBuilder
    private func part(_ part: WorkoutPart) -> some View {
        switch part {
        case .warmUp, .postWorkout:
            ProtocolCardView(rows: model.protocols(of: part)) { model.tick(protocol: $0, of: part) }
        case .exercises:
            exercises
        }
    }

    /// The cards in the session's order; a superset's members under its label, which holds the rest after a round.
    private var exercises: some View {
        let rest = model.workout.rest(at: model.moment)
        let left = model.restLeft(at: model.moment)
        let cards = model.cards
        return ForEach(Array(cards.enumerated()), id: \.element.card.id) { index, item in
            if let place = item.superset, index == 0 || cards[index - 1].superset != place {
                SectionLabel(
                    text: "Superset",
                    note: rest.flatMap { rest in
                        cards.contains { $0.superset == place && $0.card.id == rest.exerciseID } ? left : nil
                    })
            }
            ExerciseCardView(
                card: item.card,
                isOpen: model.openExercise == item.card.id,
                rest: item.superset == nil && rest?.exerciseID == item.card.id ? left : nil,
                open: { model.open(item.card.id) },
                tick: { model.tick(item.card.id, set: $0) },
                skipRest: model.skipRest
            )
        }
    }

    private var endButton: some View {
        let button = model.endButton(of: model.part)
        let fill: EndButtonStyle.Fill =
            switch button {
            case .continue(isReady: true), .finish(.everyExerciseStarted): .accent
            case .finish(.everySetLogged): .moss
            case .continue, .finish: .tonal
            }
        return Button(button.title) {
            if case .continue = button { model.continueOn() } else { model.askToFinish() }
        }
        .buttonStyle(EndButtonStyle(fill: fill))
        .accessibilityIdentifier("live.end")
    }
}

extension LiveWorkoutModel.Question {
    /// Asked in the dialog at •••, not the alert.
    fileprivate var isDialog: Bool { self != .stale }
    fileprivate var isStale: Bool { self == .stale }
}

/// The header's thin bar: how much of the workout is finished. The demo's 3 px track and grey fill.
private struct ProgressBar: View {
    let share: Double

    var body: some View {
        GeometryReader { proxy in
            Capsule().fill(Tokens.Color.border)
                .overlay(alignment: .leading) {
                    Capsule().fill(Tokens.Color.textDim)
                        .frame(width: proxy.size.width * share)
                }
        }
        .animation(Tokens.Motion.smooth, value: share)
    }
}
