import ScreenModels
import SwiftUI

/// All exercises' filter (r8c): the short sheet, Filter with the blue ✓ that applies, then what the Filter holds
/// (`ExerciseFilterForm`). Design: the All Exercises Demo's sheet (design/export/app/exercises.dc.html:
/// `padding:0 20px 8px`). Picks are kept on the sheet until ✓ (`applyF`).
struct ExerciseFilterSheet: View {
    @Binding var filter: ExerciseFilter
    @State private var draft: ExerciseFilter
    @Environment(\.dismiss) private var dismiss

    init(filter: Binding<ExerciseFilter>) {
        _filter = filter
        _draft = State(initialValue: filter.wrappedValue)
    }

    var body: some View {
        SheetFrame(title: "Filter", line: nil, height: .content, done: apply) {
            ExerciseFilterForm(filter: $draft)
        }
    }

    private func apply() {
        filter = draft
        dismiss()
    }
}
