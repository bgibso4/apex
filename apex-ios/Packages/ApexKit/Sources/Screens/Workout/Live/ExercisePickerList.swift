import ScreenModels
import SwiftUI

/// The live workout's list of exercises, Add exercise's and Swap's alike (`ExercisePicker.list`; Ben, 2026-12-05:
/// Swap's list under Suggested is "Flat rows", as Add exercise's): edge to edge, under one label with the order as
/// its note, or a label per letter, as Swap's always is (Ben, 2026-12-07: "do alphabetical like we were"). A row (`FlatPickRow`): the name, under it its equipment and how long ago, at the
/// right its last sets; one already in the workout dimmed and not tappable; one picked tinted, saying what it will
/// get, with the accent dot. Design: APEX README, "Workout session, Add exercise"; the live demo's Add sheet
/// (design/export/app/live.dc.html: a label `padding:14px 20px 8px` over a line; the dot 7 px).
struct ExercisePickerList: View {
    let picker: ExercisePicker
    let pick: (ExercisePicker.Row.ID) -> Void

    private enum Metric {
        static let label = EdgeInsets(
            top: 14, leading: Tokens.Spacing.screenPadding, bottom: 8, trailing: Tokens.Spacing.screenPadding)
        static let pickedDot: CGFloat = 7
        static let empty = EdgeInsets(
            top: 16, leading: Tokens.Spacing.screenPadding, bottom: 16, trailing: Tokens.Spacing.screenPadding)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(picker.list) { section in
                Self.label(section.label, note: section.note)
                if section.rows.isEmpty {
                    Text(picker.emptyLine)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .padding(Metric.empty)
                }
                ForEach(section.rows) { rowView($0) }
            }
        }
        .padding(.top, FlatPickRowMetric.listTop)
        // Edge to edge, as the demo draws the list: the sheet's content is inset by the screen's padding.
        .padding(.horizontal, -Tokens.Spacing.screenPadding)
    }

    /// A label over a line, with its note at the right: the list's, and "No match" over New exercise's row.
    static func label(_ text: String, note: String?) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Eyebrow(text: text)
                Spacer(minLength: FlatPickRowMetric.gap)
                if let note { Eyebrow(text: note) }
            }
            .padding(Metric.label)
            Hairline(color: Tokens.Color.listLine)
        }
    }

    private func rowView(_ row: ExercisePicker.Row) -> some View {
        FlatPickRow(
            name: row.name,
            line: row.line,
            isNew: row.isNew,
            // Already in today's workout: it says so, and cannot be added a second time (issue 316's default).
            isDisabled: row.isInWorkout,
            isPicked: row.isPicked,
            identifier: "picker.row.\(row.id)"
        ) {
            pick(row.id)
        } trailing: {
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
    }
}
