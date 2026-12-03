import ScreenModels
import SwiftUI

/// Swap's and Add exercise's sheet: the large sheet with All exercises' search and rows, those already in the
/// workout left out. Swap ("Swap for today", "Barbell Row stays in the program") swaps on a row's tap; Add exercise
/// marks the row tapped and places it with Do it next or Add to end, pinned under the list as a pair of one size
/// (the live workout's end buttons). Design: the live demo's
/// Swap and Add sheets (design/export/app/live.dc.html; its suggestions, reasons and filter are not built: NEEDS
/// BEN), All exercises' rows (`ExerciseRowView`).
struct ExercisePickerView: View {
    let model: LiveWorkoutModel
    @Binding var picker: ExercisePicker

    private enum Metric {
        /// All exercises' gap above a letter's section.
        static let sectionTop: CGFloat = 4
        static let buttonGap: CGFloat = 8
    }

    var body: some View {
        SheetFrame(title: picker.title, line: picker.line) {
            VStack(alignment: .leading, spacing: 0) {
                HistorySearchField(query: $picker.search, prompt: "Search exercises", identifier: "picker.search")
                ForEach(picker.sections) { section in
                    VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                        SectionLabel(text: section.letter)
                        Card(padding: .card(top: 0, bottom: 0)) {
                            VStack(spacing: 0) {
                                ForEach(Array(section.rows.enumerated()), id: \.element.id) { place, row in
                                    if place > 0 { Hairline() }
                                    rowButton(row)
                                }
                            }
                        }
                    }
                    .padding(.top, Metric.sectionTop)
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

    private func rowButton(_ row: ExerciseRow) -> some View {
        Button {
            model.pickRow(row.id)
        } label: {
            // The row picked is washed in the accent, as the demo's `aSel` row.
            ExerciseRowView(row: row)
                .background(picker.picked == row.id ? Tokens.Color.accentWash : .clear)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("picker.row.\(row.id)")
    }
}
