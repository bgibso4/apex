import ScreenModels
import SwiftUI
import Training

/// New exercise's and Edit exercise's fields (APEX README, "Editing an exercise"): Name, what the sheet puts under
/// it (New exercise's "Already in your list"), Body part's pills, Equipment's menu, Lift type and Progression step as
/// switches with their helper lines, Note.
/// Design: the All Exercises Demo's sheet (design/export/app/exercises.dc.html: labels 11/700 uppercase, 14 above
/// the first and 18 above the others, 8 under; the name's field 48 tall, `padding:0 14px`, radius 10, ringed in
/// the accent; the helper lines 12/500, 8 under; Equipment's capsule 40 tall, `padding:0 12px 0 14px`,
/// `gap:6px`; the note `min-height:44px;padding:11px 12px`), which is the Exercise Detail Demo's edit sheet. The
/// demo's Body part pills are ten samples: these are the app's muscles (all-exercises plan, rule 8). The field's
/// 16/600 has no token: `lead`, 15/600, as Edit session's fields.
struct ExerciseFormFields<AfterName: View>: View {
    @Bindable var draft: ExerciseDraft
    /// Lift type's helper line.
    let typeLine: String
    /// Whether the name's field has the keyboard as the form opens.
    let focusesName: ExerciseNameFocus
    @ViewBuilder let afterName: AfterName
    @FocusState private var focus: Field?
    @Environment(\.takesFocusOnAppear) private var takesFocusOnAppear

    /// The name is the field to type in. In a picture, where no field holds focus, its focused look comes from this
    /// alone, so All exercises' New exercise with a name already typed shows unfocused.
    private var nameAwaitsTyping: Bool {
        switch focusesName {
        case .never: false
        case .whileEmpty: draft.name.isEmpty
        case .always: true
        }
    }

    private enum Field { case name, note }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ExerciseFormLabel(text: "Name", top: ExerciseFormLabel.first)
            nameField
            afterName
            ExerciseFormLabel(text: "Body part")
            FlowRows(spacing: FormMetric.pillGap) {
                ForEach(Muscle.allCases, id: \.self) { muscle in
                    FilterPill(title: muscle.name, isPicked: draft.muscles.contains(muscle)) {
                        draft.toggle(muscle)
                    }
                }
            }
            ExerciseFormLabel(text: "Equipment")
            equipment
            ExerciseFormLabel(text: "Lift type")
            SegmentSwitch(
                segments: [("Automatic", .automatic), ("Main lift", .mainLift), ("Accessory", .accessory)],
                selection: $draft.liftType)
            ExerciseFormHelper(text: typeLine)
            ExerciseFormLabel(text: "Progression step")
            SegmentSwitch(segments: draft.steps.map { ($0.title, $0.value) }, selection: $draft.progressionStep)
            ExerciseFormHelper(text: "What “Felt easy” adds and “Felt hard” takes off.")
            ExerciseFormLabel(text: "Note")
            note
        }
        .keyboardForm($focus, order: [.name, .note])
        .onAppear { if nameAwaitsTyping && takesFocusOnAppear { focus = .name } }
    }

    private var nameField: some View {
        TextField(
            "Name",
            text: $draft.name,
            prompt: Text("Exercise name").foregroundStyle(Tokens.Color.textMuted)
        )
        .focused($focus, equals: .name)
        .keyboardClearField(Field.name)
        .font(Tokens.Typography.lead)
        .foregroundStyle(Tokens.Color.text)
        .padding(.horizontal, FormMetric.nameInset)
        .frame(height: FormMetric.nameHeight)
        .editFieldLook(isFocused: focus == .name || (nameAwaitsTyping && !takesFocusOnAppear))
        .accessibilityIdentifier("newExercise.name")
    }

    private var equipment: some View {
        Menu {
            Picker("Equipment", selection: $draft.equipment) {
                Text("None").tag(Equipment?.none)
                ForEach(Equipment.allCases, id: \.self) { Text($0.name).tag(Equipment?.some($0)) }
            }
        } label: {
            HStack(spacing: FormMetric.menuGap) {
                Text(draft.equipment?.name ?? "Choose")
                    .font(Tokens.Typography.field)
                    .foregroundStyle(Tokens.Color.text)
                Image(systemName: "chevron.down")
                    .resizable()
                    .scaledToFit()
                    .font(Tokens.Typography.lead)
                    .frame(width: FormMetric.chevron, height: FormMetric.chevron)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
            .padding(.leading, FormMetric.menuLeading)
            .padding(.trailing, FormMetric.menuTrailing)
            .frame(height: FormMetric.menuHeight)
            .background(Tokens.Color.tonalFill, in: .capsule)
        }
    }

    private var note: some View {
        TextField(
            "Note",
            text: $draft.note,
            prompt: Text("Add a note").foregroundStyle(Tokens.Color.textMuted),
            axis: .vertical
        )
        .focused($focus, equals: .note)
        .keyboardClearField(Field.note)
        .font(Tokens.Typography.body)
        .foregroundStyle(Tokens.Color.text)
        .padding(.vertical, FormMetric.noteVertical)
        .padding(.horizontal, FormMetric.noteHorizontal)
        .frame(minHeight: FormMetric.noteHeight)
        .editFieldLook(isFocused: focus == .note)
    }
}

/// A field's label in the exercise form: 11/700 uppercase, 18 above (14 above the first), 8 under.
struct ExerciseFormLabel: View {
    static let first: CGFloat = 14
    private static let others: CGFloat = 18
    private static let under: CGFloat = 8

    let text: String
    var top = Self.others

    var body: some View {
        Eyebrow(text: text)
            .padding(.top, top)
            .padding(.bottom, Self.under)
    }
}

/// A helper line in the exercise form: 12/500 grey, 8 under what it explains.
struct ExerciseFormHelper: View {
    private static let top: CGFloat = 8

    let text: String

    var body: some View {
        Text(text)
            .font(Tokens.Typography.helper)
            .foregroundStyle(Tokens.Color.textSecondary)
            .padding(.top, Self.top)
    }
}

/// The form's measurements (the demo's, as above).
private enum FormMetric {
    static let nameHeight: CGFloat = 48
    static let nameInset: CGFloat = 14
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

/// Whether the exercise form's name has the keyboard as the form opens (`ExerciseFormFields`).
enum ExerciseNameFocus {
    /// Edit exercise: the form opens on what it holds.
    case never
    /// All exercises' New exercise, which opens with no name.
    case whileEmpty
    /// New exercise from the live workout's picker, which opens with the name searched for, typing (n-a-form).
    case always
}
