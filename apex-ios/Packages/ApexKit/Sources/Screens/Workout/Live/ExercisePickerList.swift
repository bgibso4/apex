import ScreenModels
import SwiftUI

/// The live workout's list of exercises, Add exercise's and Swap's alike (`ExercisePicker.list`; Ben, 2026-12-05:
/// Swap's list under Suggested is "Flat rows", as Add exercise's): edge to edge, under one label with the order as
/// its note, or a label per letter. A row: the name, under it its equipment and how long ago, at the right its last
/// sets; one already in the workout dimmed and not tappable; one picked tinted, saying what it will get, with the
/// accent dot. Design: APEX README, "Workout session, Add exercise"; the live demo's Add sheet
/// (design/export/app/live.dc.html: a label `padding:14px 20px 8px` over a line; a row `min-height:58px;padding:0
/// 20px`, its line 2 under the name; the dot 7 px; the "New" tag 8 after the name).
struct ExercisePickerList: View {
    let picker: ExercisePicker
    let pick: (ExercisePicker.Row.ID) -> Void

    enum Metric {
        static let listTop: CGFloat = 6
        static let label = EdgeInsets(top: 14, leading: 20, bottom: 8, trailing: 20)
        static let rowHeight: CGFloat = 58
        static let nameToLine: CGFloat = 2
        static let rowGap: CGFloat = 12
        static let pickedDot: CGFloat = 7
        static let empty = EdgeInsets(top: 16, leading: 20, bottom: 16, trailing: 20)
        static let tagGap: CGFloat = 8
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
                ForEach(section.rows) { row in
                    rowView(row)
                    Hairline(color: Tokens.Color.listLine)
                }
            }
        }
        .padding(.top, Metric.listTop)
        // Edge to edge, as the demo draws the list: the sheet's content is inset by the screen's padding.
        .padding(.horizontal, -Tokens.Spacing.screenPadding)
    }

    /// A label over a line, with its note at the right: the list's, and "No match" over New exercise's row.
    static func label(_ text: String, note: String?) -> some View {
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

    private func rowView(_ row: ExercisePicker.Row) -> some View {
        Button {
            pick(row.id)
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
}
