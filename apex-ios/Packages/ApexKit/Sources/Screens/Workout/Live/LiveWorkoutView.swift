import Core
import ScreenModels
import SwiftUI
import Training

/// The Workout tab while a workout runs: the header (the program and week, the session's name, the progress bar,
/// the count and the clock), the parts as tabs, the part on show, and its one button pinned above the tab bar.
/// Once the page has scrolled past the header, the bar shows the session's name fitted between its buttons and the
/// progress bar under them (`Core.MiniTitle`: the demo's header "large title · fit mini title").
/// ••• holds Reorder, then Finish workout and Discard workout (Add exercise above Reorder; pull request C of
/// docs/plans/2026-12-02-live-card-actions.md). A set's numbers open the set editor's sheet; Finish workout with an
/// exercise not logged, the skip sheet.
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
        /// "Finish workout" to its "· 5 left": the demo's quiet end button, `gap:8px`.
        static let leftGap: CGFloat = 8
        /// The bar's progress bar sits this far under the bar's row, as the demo's does under its ••• row.
        static let rowToBar: CGFloat = 8
        /// The demo's eyebrow sits 10 under the 44 pt row of •••, which the system's bar draws 54 pt tall: what
        /// is left of the demo's room under its bar (20), less the bar's progress bar and its gap, which are laid
        /// out under the bar whether they show or not, as the demo's are.
        static let headerTop: CGFloat = 20 - rowToBar - bar
        /// The demo scales the bar's name down until it fits, with no floor; a floor keeps a very long name
        /// legible, cut short instead of shrunk past it. A default: no demo draws a name that long.
        static let miniTitleLeast: CGFloat = 0.6
    }

    /// Whether the bar shows the session's name and the progress bar (`MiniTitle`).
    @State private var showsMiniTitle = false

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
                        // Edit sets stays on the Exercises part (plan 2026-12-03-edit-sets).
                        .disabled(model.isEditingSets)
                        .padding(.top, Metric.headerToTabs - Tokens.Spacing.cardGap)
                    }
                    part(model.part)
                }
                .padding(.horizontal, Tokens.Spacing.screenPadding)
                .padding(.top, Metric.headerTop)
                .padding(.bottom, Tokens.Spacing.sectionGap)
            }
            .onScrollGeometryChange(for: Bool.self, of: Self.showsMiniTitle) { _, shows in
                showsMiniTitle = shows
            }
            // A scroll view does not deliver every report when several come in one frame (`PushedPage.follow`):
            // where the page comes to rest is read again, so a flick back to the top leaves nothing in the bar.
            .onScrollPhaseChange { _, phase, context in
                if phase == .idle { showsMiniTitle = Self.showsMiniTitle(context.geometry) }
            }
            // The demo's progress bar under the bar's row, a second copy of the header's: laid out always, shown with
            // the name.
            .safeAreaBar(edge: .top, spacing: 0) {
                ShareBar(share: progress, fill: Tokens.Color.textDim)
                    .frame(height: Metric.bar)
                    .padding(.top, Metric.rowToBar)
                    .padding(.horizontal, Tokens.Spacing.screenPadding)
                    .opacity(showsMiniTitle ? 1 : 0)
                    .animation(Tokens.Motion.miniTitle, value: showsMiniTitle)
            }
            // Pinned above the tab bar on every part, in every state (Ben, 2026-12-01), as a preview pins Start.
            .pinnedFoot { endButton }
            // A rest reaching zero with the app open: once, as it runs out (`RestClock.reachedZero`).
            .sensoryFeedback(trigger: restClock) { old, new in
                new.reachedZero(since: old) ? WorkoutMoment.restAtZero.tap?.feedback : nil
            }
            // A set time reaching zero logs itself; one that ran out while the app was away, as it appears.
            .onChange(of: model.timerRanOut(at: model.moment), initial: true) { _, ranOut in
                if ranOut { model.settleTimer() }
            }
        }
        // Left on automatic, a bar with something at its centre keeps a row for the system's large title under the
        // buttons, and the page starts 52 pt lower (as `TabPage`'s).
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if model.isEditingSets {
                editingBar
            } else {
                ToolbarItem(placement: .principal) {
                    // Rises the demo's 7 as it fades in, over its 0.22 s.
                    Text(model.session.name)
                        .font(Tokens.Typography.miniTitle)
                        .foregroundStyle(Tokens.Color.text)
                        .lineLimit(1)
                        .minimumScaleFactor(Metric.miniTitleLeast)
                        .opacity(showsMiniTitle ? 1 : 0)
                        .offset(y: showsMiniTitle ? 0 : Tokens.Motion.Distance.miniTitleRise)
                        .animation(Tokens.Motion.miniTitle, value: showsMiniTitle)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    // Apple's own menu, never a drawn one (APEX README, Forms and editing).
                    // The demo's glyph is white, not the accent.
                    Menu("More", systemImage: "ellipsis") {
                        Section {
                            Button("Add exercise", systemImage: "plus", action: model.openAdd)
                            // With nothing in the workout there is nothing to order, edit or finish.
                            Button("Reorder", systemImage: "line.3.horizontal", action: model.openReorder)
                                .disabled(model.isEmpty)
                            Button("Edit sets", systemImage: "pencil") {
                                withAnimation(Tokens.Motion.smooth) { model.editSets() }
                            }
                            .disabled(model.isEmpty)
                        }
                        Section {
                            Button("Finish workout", systemImage: "flag.checkered", action: model.askToFinish)
                                .disabled(model.isEmpty)
                            Button(
                                "Discard workout", systemImage: "trash", role: .destructive, action: model.askToDiscard)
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
                    editor: Binding(get: { model.editor ?? editor }, set: model.change),
                    save: model.saveEdit
                )
            }
        }
        .sheet(isPresented: isNoting) {
            if let sheet = model.noteSheet {
                NoteSheetView(
                    sheet: Binding(get: { model.noteSheet ?? sheet }, set: model.changeNote),
                    save: model.saveNote
                )
            }
        }
        .sheet(isPresented: isReordering) {
            if let sheet = model.reorderSheet { ReorderSheetView(model: model, sheet: sheet) }
        }
        .sheet(isPresented: isPicking) {
            if let picker = model.picker {
                ExercisePickerView(
                    model: model,
                    picker: Binding(get: { model.picker ?? picker }, set: model.changePicker))
            }
        }
        // Finish workout while an exercise has nothing logged (issue 152, item 6). Its close button and a swipe
        // down keep going.
        .sheet(isPresented: $model.isSkipping) {
            SkipSheetView(model: model)
        }
        // Ben's picks from the device lab (2026-12-01): `WorkoutMoment.tap`.
        .sensoryFeedback(trigger: model.felt) { _, felt in felt?.tap.feedback }
    }

    private static func showsMiniTitle(_ geometry: ScrollGeometry) -> Bool {
        MiniTitle.shows(scrolled: geometry.contentOffset.y + geometry.contentInsets.top)
    }

    /// The set editor's sheet: a swipe down or a tap outside closes it, keeping nothing.
    private var isEditing: Binding<Bool> {
        Binding(get: { model.editor != nil }, set: { if !$0 { model.cancelEdit() } })
    }

    /// The Note sheet: a swipe down or a tap outside closes it, keeping nothing.
    private var isNoting: Binding<Bool> {
        Binding(get: { model.noteSheet != nil }, set: { if !$0 { model.cancelNote() } })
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
            ShareBar(share: progress, fill: Tokens.Color.textDim)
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
            ProtocolCardView(
                rows: model.protocols(of: part),
                tick: { model.tick(protocol: $0, of: part) },
                toggleSteps: { model.toggleSteps(of: $0, in: part) }
            )
        case .exercises:
            if model.isEmpty {
                // A workout without a program, nothing in it yet (mock 2a): ••• keeps Add exercise too.
                ActionCardView(card: .emptyWorkout, primary: model.openAdd)
                    .accessibilityIdentifier("live.empty")
            } else {
                exercises
            }
        }
    }

    private var endButton: some View {
        let button = model.endButton(of: model.part)
        let fill: EndButtonStyle.Fill =
            if model.isEmpty {
                .tonal
            } else {
                switch button {
                case .continue(isReady: true, _), .finish(.everyExerciseStarted): .accent
                case .finish(.everySetLogged): .moss
                case .continue, .finish: .tonal
                }
            }
        return Button {
            if case .continue = button { model.continueOn() } else { model.askToFinish() }
        } label: {
            HStack(spacing: Metric.leftGap) {
                Text(button.title)
                if let left = button.left {
                    Text(left).foregroundStyle(Tokens.Color.textMuted)
                }
            }
        }
        .buttonStyle(EndButtonStyle(fill: fill))
        .disabled(!model.canEnd)
        .accessibilityIdentifier("live.end")
    }
}

extension LiveWorkoutModel.Question {
    /// Asked in the dialog at •••, not the alert.
    fileprivate var isDialog: Bool { self != .stale }
    fileprivate var isStale: Bool { self == .stale }
}

/// The sheets' bindings: each closes keeping or changing nothing.
extension LiveWorkoutView {
    /// Swap's or Add exercise's sheet: a swipe down or a tap outside closes it, changing nothing.
    private var isPicking: Binding<Bool> {
        Binding(get: { model.picker != nil }, set: { if !$0 { model.closePicker() } })
    }

    /// Reorder's sheet: a swipe down or a tap outside closes it, keeping nothing.
    private var isReordering: Binding<Bool> {
        Binding(get: { model.reorderSheet != nil }, set: { if !$0 { model.cancelReorder() } })
    }
}
