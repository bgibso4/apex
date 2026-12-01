import ScreenModels
import SwiftUI
import Training

/// The Workout tab while a workout runs: the header (the program and week, the session's name, the progress bar,
/// the count and the clock), the parts as tabs, the part on show, and its one button at the foot. ••• holds Finish
/// workout and Discard workout (Add exercise and Reorder come with the later part of the segment). A set's numbers
/// open the set editor's sheet; Finish workout with an exercise not logged, the skip sheet.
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
            let restClock = model.workout.restClock(at: model.moment)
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
            // A rest reaching zero with the app open: once, as it runs out (`RestClock.reachedZero`).
            .sensoryFeedback(trigger: restClock) { old, new in
                new.reachedZero(since: old) ? WorkoutMoment.restAtZero.tap?.feedback : nil
            }
            // A set time reaching zero logs itself; one that ran out while the app was away, as it appears.
            .onChange(of: model.timerRanOut(at: model.moment), initial: true) { _, ranOut in
                if ranOut { model.settleTimer() }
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
        .sheet(isPresented: isEditing) {
            if let editor = model.editor {
                SetEditorSheet(
                    editor: Binding(get: { model.editor ?? editor }, set: { model.editor = $0 }),
                    save: model.saveEdit
                )
            }
        }
        // Finish workout while an exercise has nothing logged (issue 152, item 6). Its close button and a swipe
        // down keep going.
        .sheet(isPresented: $model.isSkipping) {
            SkipSheetView(
                sheet: model.skipSheet,
                actions: SkipSheetView.Actions(
                    skip: model.skip,
                    useLastReason: model.useLastReasonForTheRest,
                    finish: model.confirmFinish,
                    keepGoing: model.keepGoing
                )
            )
        }
        // Ben's picks from the device lab (2026-12-01): `WorkoutMoment.tap`.
        .sensoryFeedback(trigger: model.felt) { _, felt in felt?.tap.feedback }
    }

    /// The set editor's sheet: a swipe down or a tap outside closes it, keeping nothing.
    private var isEditing: Binding<Bool> {
        Binding(get: { model.editor != nil }, set: { if !$0 { model.cancelEdit() } })
    }

    private var title: String {
        switch model.question {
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

    /// The cards in the session's order; a superset's members inside one card, whose heading holds the rest after
    /// a round, or the round it is on (the live demo; issue 152, 8).
    private var exercises: some View {
        let rest = model.workout.rest(at: model.moment)
        let left = model.restLeft(at: model.moment)
        return ForEach(groups, id: \.first?.card.id) { group in
            if let place = group.first?.superset {
                let resting = rest.map { rest in group.contains { $0.card.id == rest.exerciseID } } ?? false
                SupersetCardView(
                    restLeft: resting ? left : nil,
                    rounds: model.roundNote(ofSuperset: place),
                    skipRest: model.skipRest
                ) {
                    ForEach(group, id: \.card.id) { item in
                        cardView(item.card, isMember: true)
                    }
                }
            } else if let item = group.first {
                cardView(item.card, isMember: false)
            }
        }
    }

    /// The cards as they are drawn: each exercise on its own, and a superset's members together.
    private var groups: [[(card: ExerciseCard, superset: Int?)]] {
        model.cards.reduce(into: []) { groups, item in
            if let place = item.superset, groups.last?.first?.superset == place {
                groups[groups.count - 1].append(item)
            } else {
                groups.append([item])
            }
        }
    }

    /// A card, with its clock (`LiveWorkoutModel.clock(of:at:)`): a member's is its set running alone, the rest
    /// being the superset's heading's.
    private func cardView(_ card: ExerciseCard, isMember: Bool) -> some View {
        let id = card.id
        return ExerciseCardView(
            card: card,
            isOpen: model.openExercise == id,
            isMember: isMember,
            clock: model.clock(of: id, at: model.moment),
            actions: ExerciseCardView.Actions(
                open: { model.open(id) },
                close: { model.close(id) },
                tick: { model.tick(id, set: $0) },
                edit: { model.edit(id, set: $0) },
                skipRest: model.skipRest,
                rate: { model.rate(id, rpe: $0) },
                letGo: { withAnimation(Tokens.Motion.smooth) { model.ratingLetGo(id) } },
                answer: { taken in withAnimation(Tokens.Motion.smooth) { model.answer(id, taken: taken) } },
                undoAnswer: { withAnimation(Tokens.Motion.smooth) { model.undoAnswer(id) } }
            )
        )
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
