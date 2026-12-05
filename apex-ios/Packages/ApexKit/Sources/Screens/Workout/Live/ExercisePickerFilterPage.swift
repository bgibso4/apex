import ScreenModels
import SwiftUI

/// Add exercise's Filter: a page pushed inside the picker's sheet, never a sheet on it (Ben, 2026-12-03; issue 316),
/// with the back chevron at the left and the blue ✓ that applies at the right, then the rollers, the Sort and Reset
/// (`ExerciseFilterForm`). Picks are kept on the page until ✓ (the live demo's `aDraft` and `aFApply`); the chevron
/// goes back without them. Design: the live demo's Filter sheet (design/export/app/live.dc.html, `aFOpen`).
struct ExercisePickerFilterPage: View {
    @Binding var picker: ExercisePicker
    @State private var filter: ExerciseFilter
    @State private var order: ExercisePicker.Order
    @Environment(\.dismiss) private var dismiss

    init(picker: Binding<ExercisePicker>) {
        _picker = picker
        _filter = State(initialValue: picker.wrappedValue.filter)
        _order = State(initialValue: picker.wrappedValue.order)
    }

    var body: some View {
        SheetPage<ExerciseFilterForm, Never>(
            title: "Filter",
            line: nil,
            done: apply,
            canBeDone: true,
            trailing: nil,
            headerHeight: .constant(nil),
            contentHeight: .constant(nil),
            barHeight: .constant(0),
            isPushed: true,
            content: ExerciseFilterForm(filter: $filter, order: $order)
        )
        // The sheet's bar stays hidden, as on its first page, and the sheet's fill shows through.
        .toolbar(.hidden, for: .navigationBar)
        .containerBackground(.clear, for: .navigation)
    }

    private func apply() {
        picker.filter = filter
        picker.order = order
        dismiss()
    }
}
