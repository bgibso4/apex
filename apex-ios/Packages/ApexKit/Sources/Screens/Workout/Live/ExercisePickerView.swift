import ScreenModels
import SwiftUI

/// Swap's and Add exercise's sheet: the large sheet with a search field and the rows. Swap ("Swap for today",
/// "Barbell Row stays in the program") has the Add reason pill under its line (`ReasonPill`; the reason goes with
/// the swap), and lists All exercises' rows (`ExerciseRowView`) without those already in the
/// workout, and swaps on a row's tap. Add exercise has the glass filter button at the top right, blue with a dot
/// while a filter is on, which pushes its Filter page inside the sheet (`ExercisePickerFilterPage`), and its own
/// list (`ExercisePicker.list`): edge to edge, under one label with the order as its note, or a label per letter.
/// A row tapped is tinted, says what it will get and shows the accent dot; Do it next or Add to end, pinned under
/// the list as a pair of one size (the live workout's end buttons), places it. Design: APEX README, "Workout
/// session, Add exercise"; the live demo's Swap and Add sheets (design/export/app/live.dc.html: a label
/// `padding:14px 20px 8px` over a line; a row `min-height:58px;padding:0 20px`, its line 2 under the name; the dot
/// 7 px; the filter button's dot 8 px, 8 in from its corner).
struct ExercisePickerView: View {
    let model: LiveWorkoutModel
    @Binding var picker: ExercisePicker

    private enum Metric {
        /// All exercises' gap above a letter's section.
        static let sectionTop: CGFloat = 4
        static let buttonGap: CGFloat = 8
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
                        addList
                    }
                    .navigationDestination(isPresented: $picker.isFiltering) {
                        ExercisePickerFilterPage(picker: $picker)
                    }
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
                        swapList
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if picker.picked != nil {
                HStack(spacing: Metric.buttonGap) {
                    Button("Do it next") { model.addPicked(next: true) }
                        .buttonStyle(EndButtonStyle(fill: .accent))
                        .accessibilityIdentifier("picker.next")
                    Button("Add to end") { model.addPicked(next: false) }
                        .buttonStyle(EndButtonStyle(fill: .tonal))
                        .accessibilityIdentifier("picker.end")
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
        .accessibilityIdentifier("picker.filter")
    }

    // MARK: Add exercise

    private var addList: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(picker.list) { section in
                label(section)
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

    private func label(_ section: ExercisePicker.Section) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Eyebrow(text: section.label)
                Spacer(minLength: Metric.rowGap)
                if let note = section.note { Eyebrow(text: note) }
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
                    Text(row.name)
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(row.isInWorkout ? Tokens.Color.textSecondary : Tokens.Color.text)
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
