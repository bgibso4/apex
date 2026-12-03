import ScreenModels
import SwiftUI
import Training
import UIKit

/// The filter's three rollers side by side under one band (r8c): the system's picker with a column for each of
/// Body part, Equipment and Lift type, so the band runs across all three as the demo draws it. Each column's first
/// value is All. Its widths are the demo's columns (`flex:1`, `1.2`, `1.05`) and its rows 30 tall.
struct ExerciseRollers: UIViewRepresentable {
    @Binding var filter: ExerciseFilter

    static let bodyParts = ["All"] + ExerciseFilter.bodyParts.map(\.name)
    static let equipment = ["All"] + Equipment.allCases.map(\.name)
    static let kinds = ["All"] + ExerciseFilter.Kind.allCases.map(\.rawValue)
    private static let shares: [CGFloat] = [1, 1.2, 1.05]
    private static let rowHeight: CGFloat = 30

    /// The demo's row sizes by distance from the pick: 19, 16, then 14.
    private static let rowSizes: [CGFloat] = [19, 16, 14]
    /// The demo's row colours by distance from the pick (`fcol`).
    private static let rowColors = [Tokens.Color.text, Tokens.Color.textSecondary, Tokens.Color.textMuted]

    func makeUIView(context: Context) -> UIPickerView {
        let picker = UIPickerView()
        picker.dataSource = context.coordinator
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIView(_ picker: UIPickerView, context: Context) {
        context.coordinator.filter = $filter
        for (component, row) in Self.rows(of: filter).enumerated()
        where picker.selectedRow(inComponent: component) != row {
            picker.selectRow(row, inComponent: component, animated: false)
            picker.reloadComponent(component)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(filter: $filter) }

    /// Each column's row for `filter`.
    static func rows(of filter: ExerciseFilter) -> [Int] {
        [
            filter.bodyPart.flatMap { ExerciseFilter.bodyParts.firstIndex(of: $0) }.map { $0 + 1 } ?? 0,
            filter.equipment.flatMap { Equipment.allCases.firstIndex(of: $0) }.map { $0 + 1 } ?? 0,
            filter.kind.flatMap { ExerciseFilter.Kind.allCases.firstIndex(of: $0) }.map { $0 + 1 } ?? 0,
        ]
    }

    final class Coordinator: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        var filter: Binding<ExerciseFilter>
        private let columns = [ExerciseRollers.bodyParts, ExerciseRollers.equipment, ExerciseRollers.kinds]

        init(filter: Binding<ExerciseFilter>) {
            self.filter = filter
        }

        func numberOfComponents(in pickerView: UIPickerView) -> Int { columns.count }

        func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
            columns[component].count
        }

        /// The demo's type: the picked row 19/700 in the text colour, the next 16 in the secondary grey, the rest 14 in
        /// the muted one, both regular (Ben, 2026-12-03: decisions page, card 32). A row follows the pick once the
        /// wheel settles.
        func pickerView(
            _ pickerView: UIPickerView,
            viewForRow row: Int,
            forComponent component: Int,
            reusing view: UIView?
        ) -> UIView {
            let label = view as? UILabel ?? UILabel()
            let distance = abs(row - pickerView.selectedRow(inComponent: component))
            label.text = columns[component][row]
            label.textAlignment = .center
            label.adjustsFontSizeToFitWidth = true
            label.font = .systemFont(
                ofSize: ExerciseRollers.rowSizes[min(distance, ExerciseRollers.rowSizes.count - 1)],
                weight: distance == 0 ? .bold : .regular)
            label.textColor = UIColor(ExerciseRollers.rowColors[min(distance, ExerciseRollers.rowColors.count - 1)])
            return label
        }

        func pickerView(_ pickerView: UIPickerView, rowHeightForComponent component: Int) -> CGFloat {
            ExerciseRollers.rowHeight
        }

        func pickerView(_ pickerView: UIPickerView, widthForComponent component: Int) -> CGFloat {
            pickerView.bounds.width * ExerciseRollers.shares[component] / ExerciseRollers.shares.reduce(0, +)
        }

        func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
            var picked = filter.wrappedValue
            switch component {
            case 0: picked.bodyPart = row == 0 ? nil : ExerciseFilter.bodyParts[row - 1]
            case 1: picked.equipment = row == 0 ? nil : Equipment.allCases[row - 1]
            default: picked.kind = row == 0 ? nil : ExerciseFilter.Kind.allCases[row - 1]
            }
            filter.wrappedValue = picked
            pickerView.reloadComponent(component)
        }
    }
}
