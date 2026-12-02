import ScreenModels
import SwiftUI
import Training

/// New exercise (r9a): the large sheet, its ✓ grey until a name; Name, "Already in your list" while the name
/// matches (r12a), Body part's pills, Equipment's menu, Lift type and Progression step as switches with their
/// helper lines, Note. On ✓ a name already in the list asks in the system's alert (r10b, 19a).
/// Design: the All Exercises Demo's sheet (design/export/app/exercises.dc.html: labels 11/700 uppercase, 14 above
/// the first and 18 above the others, 8 under; the name's field 48 tall, `padding:0 14px`, radius 10, ringed in
/// the accent; the matches in the field's fill, `padding:0 14px`, rows `min-height:44px;gap:10px`, the name 14/700,
/// the day 12/500 grey; the helper lines 12/500, 8 under; Equipment's capsule 40 tall, `padding:0 12px 0 14px`,
/// `gap:6px`; the note `min-height:44px;padding:11px 12px`). The demo's Body part pills are ten samples: these are
/// the app's muscles (plan rule 8). The field's 16/600 has no token: `lead`, 15/600, as Edit session's fields.
struct NewExerciseSheet: View {
    @Bindable var model: NewExerciseModel
    @FocusState private var focus: Field?

    private enum Field { case name, note }

    private enum Metric {
        static let firstLabelTop: CGFloat = 14
        static let labelTop: CGFloat = 18
        static let labelBottom: CGFloat = 8
        static let nameHeight: CGFloat = 48
        static let nameInset: CGFloat = 14
        static let matchInset: CGFloat = 14
        static let matchRow: CGFloat = 44
        static let matchGap: CGFloat = 10
        static let helperTop: CGFloat = 8
        static let pillGap: CGFloat = 8
        static let menuHeight: CGFloat = 40
        static let menuLeading: CGFloat = 14
        static let menuTrailing: CGFloat = 12
        static let menuGap: CGFloat = 6
        static let chevron: CGFloat = 12
        static let noteHeight: CGFloat = 44
        static let noteVertical: CGFloat = 11
        static let noteHorizontal: CGFloat = 12
    }

    var body: some View {
        SheetFrame(title: "New exercise", line: nil, done: model.save, canBeDone: model.canSave) {
            VStack(alignment: .leading, spacing: 0) {
                label("Name", top: Metric.firstLabelTop)
                nameField
                if !model.matches.shown.isEmpty { matches }
                label("Body part")
                FlowRows(spacing: Metric.pillGap) {
                    ForEach(Muscle.allCases, id: \.self) { muscle in
                        FilterPill(title: muscle.name, isPicked: model.muscles.contains(muscle)) {
                            model.toggle(muscle)
                        }
                    }
                }
                label("Equipment")
                equipment
                label("Lift type")
                SegmentSwitch(
                    segments: [("Automatic", .automatic), ("Main lift", .mainLift), ("Accessory", .accessory)],
                    selection: $model.liftType)
                helper("Main lift if your program includes it; otherwise an accessory.")
                label("Progression step")
                SegmentSwitch(
                    segments: [("2.5 lb", 2.5), ("5 lb", 5), ("10 lb", 10)], selection: $model.progressionStep)
                helper("What “Felt easy” adds and “Felt hard” takes off.")
                label("Note")
                note
            }
        }
        .onAppear { if model.name.isEmpty { focus = .name } }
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

    private func label(_ text: String, top: CGFloat = Metric.labelTop) -> some View {
        Eyebrow(text: text)
            .padding(.top, top)
            .padding(.bottom, Metric.labelBottom)
    }

    private func helper(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Typography.helper)
            .foregroundStyle(Tokens.Color.textSecondary)
            .padding(.top, Metric.helperTop)
    }

    private var nameField: some View {
        TextField(
            "Name",
            text: $model.name,
            prompt: Text("Exercise name").foregroundStyle(Tokens.Color.textMuted)
        )
        .focused($focus, equals: .name)
        .submitLabel(.done)
        .font(Tokens.Typography.lead)
        .foregroundStyle(Tokens.Color.text)
        .padding(.horizontal, Metric.nameInset)
        .frame(height: Metric.nameHeight)
        .editFieldLook(isFocused: focus == .name)
        .accessibilityIdentifier("newExercise.name")
    }

    private var matches: some View {
        VStack(alignment: .leading, spacing: 0) {
            label("Already in your list")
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
            if let more = model.matches.moreLine { helper(more) }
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

    private var equipment: some View {
        Menu {
            Picker("Equipment", selection: $model.equipment) {
                Text("None").tag(Equipment?.none)
                ForEach(Equipment.allCases, id: \.self) { Text($0.name).tag(Equipment?.some($0)) }
            }
        } label: {
            HStack(spacing: Metric.menuGap) {
                Text(model.equipment?.name ?? "Choose")
                    .font(Tokens.Typography.field)
                    .foregroundStyle(Tokens.Color.text)
                Image(systemName: "chevron.down")
                    .resizable()
                    .scaledToFit()
                    .font(Tokens.Typography.lead)
                    .frame(width: Metric.chevron, height: Metric.chevron)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
            .padding(.leading, Metric.menuLeading)
            .padding(.trailing, Metric.menuTrailing)
            .frame(height: Metric.menuHeight)
            .background(Tokens.Color.tonalFill, in: .capsule)
        }
    }

    private var note: some View {
        TextField(
            "Note",
            text: $model.note,
            prompt: Text("Add a note").foregroundStyle(Tokens.Color.textMuted),
            axis: .vertical
        )
        .focused($focus, equals: .note)
        .font(Tokens.Typography.body)
        .foregroundStyle(Tokens.Color.text)
        .padding(.vertical, Metric.noteVertical)
        .padding(.horizontal, Metric.noteHorizontal)
        .frame(minHeight: Metric.noteHeight)
        .editFieldLook(isFocused: focus == .note)
    }
}
