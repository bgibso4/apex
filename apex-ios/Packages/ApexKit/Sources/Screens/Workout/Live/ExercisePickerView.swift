import ScreenModels
import SwiftUI

/// Swap's and Add exercise's sheet: the large sheet with a search field and the rows. Swap ("Swap for today",
/// "Barbell Row stays in the program") has the Add reason pill under its line (`ReasonPill`; the reason goes with
/// the swap and reorders Suggested), then Suggested (`SwapSuggestedList`, gone while he types), then All
/// exercises' rows (`ExerciseRowView`) without those already in the workout, and swaps on a row's tap. Add exercise has the glass filter button at the top right, blue with a dot
/// while a filter is on, which pushes its Filter page inside the sheet (`ExercisePickerFilterPage`), and its own
/// list (`ExercisePicker.list`): edge to edge, under one label with the order as its note, or a label per letter.
/// A row tapped is tinted, says what it will get and shows the accent dot; Do it next or Add to end, two equal
/// capsules floating over the list (`CapsuleButtonStyle`; the demo's `aHasSel`: 14 in, `gap:10px`), places it.
/// When a search finds nothing, either list is one row, New exercise "<typed name>" ›, which pushes New exercise's
/// form inside the sheet (`NewExercisePage`; Ben's pick C, 2026-12-04, n-c-row: under "No match", the plus in a 28 pt
/// circle of the accent at 14%, the chevron as History's rows); the exercise it makes comes back first, picked and
/// tagged "New" (n-a-saved). Design: APEX README, "Workout
/// session, Add exercise"; the live demo's Swap and Add sheets (design/export/app/live.dc.html: a label
/// `padding:14px 20px 8px` over a line; a row `min-height:58px;padding:0 20px`, its line 2 under the name; the dot
/// 7 px; the filter button's dot 8 px, 8 in from its corner).
struct ExercisePickerView: View {
    let model: LiveWorkoutModel
    @Binding var picker: ExercisePicker

    private enum Metric {
        /// All exercises' gap above a letter's section.
        static let sectionTop: CGFloat = 4
        /// The picked pair: `gap:10px` (`aHasSel`).
        static let pairGap: CGFloat = 10
        static let listTop: CGFloat = 6
        static let label = EdgeInsets(top: 14, leading: 20, bottom: 8, trailing: 20)
        static let rowHeight: CGFloat = 58
        static let nameToLine: CGFloat = 2
        static let rowGap: CGFloat = 12
        static let pickedDot: CGFloat = 7
        static let empty = EdgeInsets(top: 16, leading: 20, bottom: 16, trailing: 20)
        static let filterDot: CGFloat = 8
        static let filterDotInset: CGFloat = 8
        /// Swap's reason pill, centred under the line, then the search.
        static let reasonToSearch: CGFloat = 12
        /// n-c-row's plus: a 28 px circle.
        static let plusCircle: CGFloat = 28
        /// n-a-saved: the "New" tag 8 after the name.
        static let tagGap: CGFloat = 8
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
                        if let name = picker.newExerciseName { noMatch(name) } else { addList }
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
                            SwapSuggestedList(rows: picker.suggested, pick: model.pickRow)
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
            label("No match", note: nil)
            Button(action: model.newExerciseTapped) {
                HStack(spacing: Metric.rowGap) {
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
                .frame(minHeight: Metric.rowHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("picker.newExercise")
            Hairline(color: Tokens.Color.listLine)
        }
        .padding(.top, Metric.listTop)
        // Edge to edge, as Add exercise's list.
        .padding(.horizontal, -Tokens.Spacing.screenPadding)
    }

    // MARK: Add exercise

    private var addList: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(picker.list) { section in
                label(section.label, note: section.note)
                if section.rows.isEmpty {
                    Text(picker.emptyLine)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .padding(Metric.empty)
                }
                ForEach(section.rows) { row in
                    addRow(row)
                    Hairline(color: Tokens.Color.listLine)
                }
            }
        }
        .padding(.top, Metric.listTop)
        // Edge to edge, as the demo draws the list: the sheet's content is inset by the screen's padding.
        .padding(.horizontal, -Tokens.Spacing.screenPadding)
    }

    private func label(_ text: String, note: String?) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Eyebrow(text: text)
                Spacer(minLength: Metric.rowGap)
                if let note { Eyebrow(text: note) }
            }
            .padding(Metric.label)
            Hairline(color: Tokens.Color.listLine)
        }
    }

    private func addRow(_ row: ExercisePicker.Row) -> some View {
        Button {
            model.pickRow(row.id)
        } label: {
            HStack(spacing: Metric.rowGap) {
                VStack(alignment: .leading, spacing: Metric.nameToLine) {
                    HStack(spacing: Metric.tagGap) {
                        Text(row.name)
                            .font(Tokens.Typography.cardName)
                            .foregroundStyle(row.isInWorkout ? Tokens.Color.textSecondary : Tokens.Color.text)
                        if row.isNew { Tag(text: "New", isQuiet: true) }
                    }
                    Text(row.line)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(row.isInWorkout ? Tokens.Color.textMuted : Tokens.Color.textSecondary)
                        .monospacedDigit()
                }
                Spacer(minLength: 0)
                if let history = row.history {
                    Text(history)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textMuted)
                        .monospacedDigit()
                        .multilineTextAlignment(.trailing)
                } else {
                    Circle().fill(Tokens.Color.accent).frame(width: Metric.pickedDot, height: Metric.pickedDot)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
            .frame(minHeight: Metric.rowHeight)
            .background(row.isPicked ? Tokens.Color.rowPicked : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // Already in today's workout: it says so, and cannot be added a second time (issue 316's default).
        .disabled(row.isInWorkout)
        .accessibilityIdentifier("picker.row.\(row.id)")
    }

    // MARK: Swap

    private var swapList: some View {
        ForEach(picker.sections) { section in
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                SectionLabel(text: section.letter)
                Card(padding: .card(top: 0, bottom: 0)) {
                    VStack(spacing: 0) {
                        ForEach(Array(section.rows.enumerated()), id: \.element.id) { place, row in
                            if place > 0 { Hairline() }
                            swapRow(row)
                        }
                    }
                }
            }
            .padding(.top, Metric.sectionTop)
        }
    }

    private func swapRow(_ row: ExerciseRow) -> some View {
        Button {
            model.pickRow(row.id)
        } label: {
            ExerciseRowView(row: row)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("picker.row.\(row.id)")
    }
}
