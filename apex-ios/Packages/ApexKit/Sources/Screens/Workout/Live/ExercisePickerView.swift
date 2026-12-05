import ScreenModels
import SwiftUI

/// Swap's and Add exercise's sheet: the large sheet with a search field and the list (`ExercisePickerList`, the
/// same flat rows in both: Ben, 2026-12-05). Swap ("Swap for today", "Barbell Row stays in the program") has the
/// Add reason pill under its line (`ReasonPill`; the reason goes with the swap and reorders Suggested), then
/// Suggested (`SwapSuggestedList`, gone while he types), then the list without those already in the workout, and
/// swaps on a row's tap. Add exercise has the glass filter button at the top right, blue with a dot while a filter
/// is on, which pushes its Filter page inside the sheet (`ExercisePickerFilterPage`). A row tapped there is tinted,
/// says what it will get and shows the accent dot; Do it next or Add to end, pinned under the list as a pair of one
/// size (the live workout's end buttons), places it.
/// When a search finds nothing, either list is one row, New exercise "<typed name>" ›, which pushes New exercise's
/// form inside the sheet (`NewExercisePage`; Ben's pick C, 2026-12-04, n-c-row: under "No match", the plus in a 28 pt
/// circle of the accent at 14%, the chevron as History's rows); the exercise it makes comes back first, picked and
/// tagged "New" (n-a-saved). Design: APEX README, "Workout session, Add exercise"; the live demo's Swap and Add
/// sheets (design/export/app/live.dc.html: the filter button's dot 8 px, 8 in from its corner).
struct ExercisePickerView: View {
    let model: LiveWorkoutModel
    @Binding var picker: ExercisePicker

    private enum Metric {
        static let buttonGap: CGFloat = 8
        static let filterDot: CGFloat = 8
        static let filterDotInset: CGFloat = 8
        /// Swap's reason pill, centred under the line, then the search.
        static let reasonToSearch: CGFloat = 12
        /// n-c-row's plus: a 28 px circle.
        static let plusCircle: CGFloat = 28
    }

    /// The form pushed inside the sheet while it is open; its chevron sets it back.
    private var isMakingExercise: Binding<Bool> {
        Binding(get: { model.newExercise != nil }, set: { if !$0 { model.closeNewExercise() } })
    }

    var body: some View {
        Group {
            switch picker.purpose {
            case .add:
                SheetFrame(title: picker.title, line: picker.line) {
                    filterButton
                } content: {
                    VStack(alignment: .leading, spacing: 0) {
                        search
                        if let name = picker.newExerciseName {
                            noMatch(name)
                        } else {
                            ExercisePickerList(picker: picker, pick: model.pickRow)
                        }
                    }
                    .navigationDestination(isPresented: $picker.isFiltering) {
                        ExercisePickerFilterPage(picker: $picker)
                    }
                    .navigationDestination(isPresented: isMakingExercise) { newExercisePage }
                }
            case .swap:
                SheetFrame(title: picker.title, line: picker.line) {
                    VStack(alignment: .leading, spacing: 0) {
                        ReasonPill(label: picker.reasonLabel, picked: picker.reason, title: \.title) {
                            picker.pickReason($0)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, Metric.reasonToSearch)
                        search
                        if let name = picker.newExerciseName {
                            noMatch(name)
                        } else {
                            SwapSuggestedList(rows: picker.suggested, pick: model.pickRow)
                            ExercisePickerList(picker: picker, pick: model.pickRow)
                        }
                    }
                    .navigationDestination(isPresented: isMakingExercise) { newExercisePage }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if picker.picked != nil {
                HStack(spacing: Metric.buttonGap) {
                    if picker.asksWhere {
                        Button("Do it next") { model.addPicked(next: true) }
                            .buttonStyle(EndButtonStyle(fill: .accent))
                            .accessibilityIdentifier("picker.next")
                        Button("Add to end") { model.addPicked(next: false) }
                            .buttonStyle(EndButtonStyle(fill: .tonal))
                            .accessibilityIdentifier("picker.end")
                    } else {
                        // The workout is empty: both would place it alike, so one Add (mock 3).
                        Button("Add") { model.addPicked(next: false) }
                            .buttonStyle(EndButtonStyle(fill: .accent))
                            .accessibilityIdentifier("picker.add")
                    }
                }
                .padding(Tokens.Spacing.screenPadding)
                .background(Tokens.Color.sheet)
            }
        }
    }

    private var search: some View {
        HistorySearchField(query: $picker.search, prompt: "Search exercises", identifier: "picker.search")
    }

    /// All exercises' glass filter button: blue with its dot while a roller is off All. A sort alone lights neither.
    private var filterButton: some View {
        Button {
            // The demo lets the row picked go as its Filter opens (`aFOpenT`).
            picker.openFilter()
        } label: {
            Image(systemName: "slider.horizontal.3")
                .foregroundStyle(picker.filter.isOn ? Tokens.Color.accent : Tokens.Color.text)
                .frame(width: Tokens.Size.tapTarget, height: Tokens.Size.tapTarget)
                .overlay(alignment: .topTrailing) {
                    if picker.filter.isOn {
                        Circle()
                            .fill(Tokens.Color.accent)
                            .frame(width: Metric.filterDot, height: Metric.filterDot)
                            .padding(Metric.filterDotInset)
                    }
                }
        }
        .sheetGlassButton()
        .accessibilityIdentifier("picker.filter")
    }

    // MARK: New exercise

    @ViewBuilder private var newExercisePage: some View {
        if let form = model.newExercise { NewExercisePage(model: form) }
    }

    /// n-c-row: "No match", then the one row that opens New exercise with the typed name.
    private func noMatch(_ name: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ExercisePickerList.label("No match", note: nil)
            Button(action: model.newExerciseTapped) {
                HStack(spacing: ExercisePickerList.Metric.rowGap) {
                    Image(systemName: "plus")
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.accent)
                        .frame(width: Metric.plusCircle, height: Metric.plusCircle)
                        .background(Tokens.Color.plusFill, in: Circle())
                    Text("New exercise “\(name)”")
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.text)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right")
                        .font(Tokens.Typography.eyebrow)
                        .foregroundStyle(Tokens.Color.textMuted)
                }
                .padding(.horizontal, Tokens.Spacing.screenPadding)
                .frame(minHeight: ExercisePickerList.Metric.rowHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("picker.newExercise")
            Hairline(color: Tokens.Color.listLine)
        }
        .padding(.top, ExercisePickerList.Metric.listTop)
        // Edge to edge, as Add exercise's list.
        .padding(.horizontal, -Tokens.Spacing.screenPadding)
    }
}
