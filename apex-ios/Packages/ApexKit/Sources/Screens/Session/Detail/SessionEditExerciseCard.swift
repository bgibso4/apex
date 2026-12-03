import ScreenModels
import SwiftUI
import Training

/// An exercise in Edit session: its name and target, its RPE as a field at the top right, a row of fields for each
/// set under the read page's column headings, each ending in its own trash and swiped to the demo's, then Add set
/// (tonal, full width) beside the remove-exercise trash, then its note (session-decisions, turns 9a and 10a,
/// Locked). The set's own trash is not in the demo: Ben asked how to delete a set (decisions page, card 15), and the
/// lead chose a visible one, the remove-exercise trash's look, with the swipe kept (NEEDS BEN).
/// Design: the demo's edit card (`padding:14px 16px 4px`; the RPE label 8 from its 52-wide field; headings
/// `margin:12px 0 2px`; columns `48px 1fr 104px`, or `48px 104px`, 12 apart; Add set's row `margin:6px 0 0`,
/// `gap:8px`, 40 high, the accent at a tenth; the trash 40 square, `tonalFill`, `textSecondary`); its note field
/// closes the card (`margin:10px 0; padding-top:10px` under a hairline).
struct SessionEditExerciseCard: View {
    let card: SessionExerciseCard
    @Binding var draft: SessionDraft
    let focus: FocusState<SessionEditField.Key?>.Binding
    let askToRemove: () -> Void

    private enum Metric {
        static let card = EdgeInsets.card(bottom: 4)
        static let nameToTarget: CGFloat = 2
        static let headerGap: CGFloat = 10
        static let rpeGap: CGFloat = 8
        static let rpeField: CGFloat = 52
        static let headingsTop: CGFloat = 12
        static let headingsBottom: CGFloat = 2
        static let columnGap: CGFloat = 12
        static let setColumn: CGFloat = 48
        static let valueColumn: CGFloat = 104
        static let actionsTop: CGFloat = 6
        static let actionsGap: CGFloat = 8
        static let action: CGFloat = 40
        static let foot: CGFloat = 10
    }

    var body: some View {
        Card(padding: Metric.card) {
            VStack(alignment: .leading, spacing: 0) {
                header
                columns(
                    Eyebrow(text: "Set"),
                    card.loadHeading.map { Eyebrow(text: $0) },
                    Eyebrow(text: card.valueHeading ?? ""),
                    trash: Color.clear.frame(height: 0)
                )
                .padding(.top, Metric.headingsTop)
                .padding(.bottom, Metric.headingsBottom)
                ForEach(Array(draft.sets(of: card.id).enumerated()), id: \.offset) { index, values in
                    SwipeToTrash(
                        remove: { draft.removeSet(of: card.id, number: index + 1) },
                        content: { row(number: index + 1, values: values) }
                    )
                }
                actions
                    .padding(.top, Metric.actionsTop)
                    .padding(.bottom, Metric.foot)
                Hairline()
                SessionNoteField(id: .note(card.id), text: $draft.notes[card.id], focus: focus)
                    .padding(.vertical, Metric.foot)
            }
        }
    }

    private var header: some View {
        HStack(spacing: Metric.headerGap) {
            VStack(alignment: .leading, spacing: Metric.nameToTarget) {
                Text(card.name)
                    .font(Tokens.Typography.recordValue)
                    .foregroundStyle(Tokens.Color.text)
                Text(card.target)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: Metric.rpeGap) {
                Eyebrow(text: "RPE")
                SessionEditField(
                    id: .init(exercise: card.id, set: 0, column: 0),
                    value: draft.ratings[card.id].map(String.init) ?? "",
                    focus: focus
                ) { text in
                    var values = SetValues(reps: draft.ratings[card.id])
                    SetField.reps.write(text, to: &values)
                    draft.rate(card.id, values.reps)
                }
                .multilineTextAlignment(.center)
                .frame(width: Metric.rpeField)
            }
        }
    }

    private func row(number: Int, values: SetValues) -> some View {
        columns(
            Text("\(number)")
                .font(Tokens.Typography.cardName)
                .foregroundStyle(Tokens.Color.textMuted),
            card.loadField.map { field(number: number, column: 1, field: $0, values: values, unit: card.loadUnit) },
            card.valueField.map { field(number: number, column: 2, field: $0, values: values, unit: card.valueUnit) },
            trash: trash("Delete set") {
                withAnimation(Tokens.Motion.smooth) { draft.removeSet(of: card.id, number: number) }
            }
        )
    }

    private func field(number: Int, column: Int, field: SetField, values: SetValues, unit: String?) -> some View {
        SessionEditField(
            id: .init(exercise: card.id, set: number, column: column),
            value: field.text(of: values),
            unit: unit,
            isDecimal: field == .pounds,
            focus: focus
        ) { text in
            var changed = values
            field.write(text, to: &changed)
            draft.change(card.id, set: number, to: changed)
        }
    }

    private var actions: some View {
        HStack(spacing: Metric.actionsGap) {
            Button("Add set", systemImage: "plus") {
                withAnimation(Tokens.Motion.smooth) { draft.addSet(to: card.id) }
            }
            .font(Tokens.Typography.buttonSecondary)
            .foregroundStyle(Tokens.Color.accent)
            .frame(maxWidth: .infinity, minHeight: Metric.action)
            .background(Tokens.Color.accentTint, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
            trash("Remove exercise", action: askToRemove)
        }
        .buttonStyle(.plain)
    }

    /// The form's trash: icon only, 40 square, grey on the tonal fill.
    private func trash(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, systemImage: "trash", action: action)
            .labelStyle(.iconOnly)
            .font(Tokens.Typography.lead)
            .foregroundStyle(Tokens.Color.textSecondary)
            .frame(width: Metric.action, height: Metric.action)
            .background(Tokens.Color.tonalFill, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
            .buttonStyle(.plain)
    }

    /// Set, the load column when there is one, then the value when there is one, on the demo's grid; the set's
    /// trash last, at the row's end.
    private func columns(
        _ set: some View, _ load: (some View)?, _ value: (some View)?, trash: some View
    ) -> some View {
        HStack(spacing: Metric.columnGap) {
            set.frame(width: Metric.setColumn, alignment: .leading)
            if let load {
                load.frame(maxWidth: .infinity, alignment: .leading)
            }
            if let value {
                value.frame(width: Metric.valueColumn, alignment: .leading)
            }
            if load == nil { Spacer(minLength: 0) }
            trash.frame(width: Metric.action)
        }
    }
}
