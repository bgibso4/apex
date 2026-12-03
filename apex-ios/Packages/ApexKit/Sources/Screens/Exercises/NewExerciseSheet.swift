import ScreenModels
import SwiftUI
import Training

/// New exercise (r9a): the large sheet, its ✓ grey until a name; the exercise form (`ExerciseFormFields`), with
/// "Already in your list" under the name while it matches (r12a). On ✓ a name already in the list asks in the
/// system's alert (r10b, 19a).
/// Design: the All Exercises Demo's sheet (design/export/app/exercises.dc.html: the matches in the field's fill,
/// `padding:0 14px`, rows `min-height:44px;gap:10px`, the name 14/700, the day 12/500 grey).
struct NewExerciseSheet: View {
    @Bindable var model: NewExerciseModel

    private enum Metric {
        static let matchInset: CGFloat = 14
        static let matchRow: CGFloat = 44
        static let matchGap: CGFloat = 10
    }

    var body: some View {
        SheetFrame(title: "New exercise", line: nil, done: model.save, canBeDone: model.draft.canSave) {
            ExerciseFormFields(
                draft: model.draft,
                typeLine: "Main lift if your program includes it; otherwise an accessory.",
                focusesName: true
            ) {
                if !model.matches.shown.isEmpty { matches }
            }
        }
        .alert(
            model.duplicate?.title ?? "",
            isPresented: Binding(holding: $model.duplicate),
            presenting: model.duplicate
        ) { duplicate in
            Button(duplicate.keep) { model.keepDuplicate(duplicate) }
            Button("Add anyway", action: model.addAnyway)
        } message: { duplicate in
            Text(duplicate.message)
        }
        .failureAlert("Could not keep the exercise", failure: $model.failure)
    }

    private var matches: some View {
        VStack(alignment: .leading, spacing: 0) {
            ExerciseFormLabel(text: "Already in your list")
            VStack(spacing: 0) {
                ForEach(Array(model.matches.shown.enumerated()), id: \.element.id) { place, match in
                    if place > 0 { Hairline() }
                    Button {
                        model.openMatch(match.id)
                    } label: {
                        matchRow(match)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, Metric.matchInset)
            .background(Tokens.Color.tonalFill, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
            if let more = model.matches.moreLine { ExerciseFormHelper(text: more) }
        }
    }

    private func matchRow(_ match: ExerciseMatches.Match) -> some View {
        HStack(spacing: Metric.matchGap) {
            Text(match.name)
                .font(Tokens.Typography.cardName)
                .foregroundStyle(Tokens.Color.text)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            if match.isArchived {
                Tag(text: "Archived", isQuiet: true)
            } else {
                Text(match.line)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textMuted)
                    .monospacedDigit()
            }
        }
        .frame(minHeight: Metric.matchRow)
        .contentShape(Rectangle())
    }
}
