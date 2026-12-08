import ScreenModels
import SwiftUI

/// Swap's and Add exercise's sheet: the large sheet with a search field and the list (`ExercisePickerList`, the
/// same flat rows in both: Ben, 2026-12-05 and 2026-12-07, "All flat rows"). Swap ("Swap for today", "Barbell Row
/// stays in the program") has the Add reason pill under its line (`ReasonPill`; the reason goes with the swap and
/// reorders Suggested), then Suggested (`SwapSuggestedList`, gone while he types), then the list without those
/// already in the workout, and swaps on a row's tap. Add exercise has the glass filter button at the top right, blue
/// with a dot while a filter is on, which pushes its Filter page inside the sheet (`ExercisePickerFilterPage`). A row
/// tapped there is tinted, says what it will get and shows the accent dot; Do it next or Add to end, two equal
/// capsules floating over the list (`CapsuleButtonStyle`; the demo's `aHasSel`: 14 in, `gap:10px`), places it.
/// When a search finds nothing, either list is one row, New exercise "<typed name>" ›, which pushes New exercise's
/// form inside the sheet (`NewExercisePage`; Ben's pick C, 2026-12-04, n-c-row: under "No match", the plus in a 28 pt
/// circle of the accent at 14%, the chevron as History's rows); the exercise it makes comes back first, picked and
/// tagged "New" (n-a-saved). Design: APEX README, "Workout
/// session, Add exercise"; the live demo's Swap and Add sheets (design/export/app/live.dc.html: the filter button's
/// dot 8 px, 8 in from its corner).
struct ExercisePickerView: View {
    let model: LiveWorkoutModel
    @Binding var picker: ExercisePicker

    private enum Metric {
        /// The picked pair: `gap:10px` (`aHasSel`).
        static let pairGap: CGFloat = 10
        static let filterDot: CGFloat = 8
        static let filterDotInset: CGFloat = 8
        /// Swap's reason pill, centred under the line, then the search.
        static let reasonToSearch: CGFloat = 12
        /// n-c-row's plus: a 28 px circle.
        static let plusCircle: CGFloat = 28
    }

    #if DEBUG
        /// The lab's trial switch for Swap's list (`SwapListStyle`), flat rows until it says Cards.
        @AppStorage(SwapListSetting.key) private var swapListStyle = SwapListStyle.standard
    #endif

    /// Swap's Suggested and list: flat rows, or in Debug builds the lab's Cards while its switch says so.
    @ViewBuilder private var swapList: some View {
        #if DEBUG
            if swapListStyle == .cards {
                SwapCardsList(picker: picker, pick: model.pickRow)
            } else {
                flatSwapList
            }
        #else
            flatSwapList
        #endif
    }

    @ViewBuilder private var flatSwapList: some View {
        SwapSuggestedList(rows: picker.suggested, pick: model.pickRow)
        ExercisePickerList(picker: picker, pick: model.pickRow)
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
            case .swap, .replace:
                SheetFrame(title: picker.title, line: picker.line) {
                    VStack(alignment: .leading, spacing: 0) {
                        // A swap on an added exercise keeps no reason: no pill.
                        if picker.takesReason {
                            ReasonPill(label: picker.reasonLabel, picked: picker.reason, title: \.title) {
                                picker.pickReason($0)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.bottom, Metric.reasonToSearch)
                        }
                        search
                        if let name = picker.newExerciseName {
                            noMatch(name)
                        } else {
                            swapList
                        }
                    }
                    .navigationDestination(isPresented: isMakingExercise) { newExercisePage }
                }
            }
        }
        // The pair floats over the list, which runs on under it; the inset keeps room under the last row so it can
        // scroll clear of them. The demo floats it 26 over the foot of a sheet that stops 8 above the screen's: 34
        // from the screen's foot, which is where the safe area ends on the iPhone, so it sits on the safe area.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if picker.picked != nil {
                HStack(spacing: Metric.pairGap) {
                    if picker.asksWhere {
                        Button("Do it next") { model.addPicked(next: true) }
                            .buttonStyle(CapsuleButtonStyle(fill: .accent))
                            .accessibilityIdentifier("picker.next")
                        Button("Add to end") { model.addPicked(next: false) }
                            .buttonStyle(CapsuleButtonStyle(fill: .glass))
                            .accessibilityIdentifier("picker.end")
                    } else {
                        // The workout is empty: both would place it alike, so one Add (mock 3).
                        Button("Add") { model.addPicked(next: false) }
                            .buttonStyle(CapsuleButtonStyle(fill: .accent))
                            .accessibilityIdentifier("picker.add")
                    }
                }
                .padding(.horizontal, Tokens.Spacing.sheetInset)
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
            FilterGlyph(isOn: picker.filter.isOn)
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
                HStack(spacing: FlatPickRowMetric.gap) {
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
                .frame(minHeight: FlatPickRowMetric.height)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("picker.newExercise")
            Hairline(color: Tokens.Color.listLine)
        }
        .padding(.top, FlatPickRowMetric.listTop)
        // Edge to edge, as Add exercise's list.
        .padding(.horizontal, -Tokens.Spacing.screenPadding)
    }
}
