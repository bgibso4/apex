import ScreenModels
import SwiftUI
import Training

/// New exercise's and Edit exercise's fields (APEX README, "Editing an exercise"): Name, what the sheet puts under
/// it (New exercise's "Already in your list"), Body part's pills, Equipment's menu, Counted by, Weight, Lift type and
/// Progression step as switches with their helper lines, Note. Counted by and Weight are the exercise form page's
/// (2026-12-23, A: under Equipment, a helper line each; on a built-in nothing lit, the library's segment brighter;
/// Progression step's label says "none for distance" where it has no switch).
/// Design: the All Exercises Demo's sheet (design/export/app/exercises.dc.html: labels 11/700 uppercase, 14 above
/// the first and 18 above the others, 8 under; the name's field 48 tall, `padding:0 14px`, radius 10, ringed in
/// the accent; the helper lines 12/500, 8 under; Equipment's capsule 40 tall, `padding:0 12px 0 14px`,
/// `gap:6px`; the note is `FormNoteField`; a focused field keeps the tonal fill under its ring), which is the
/// Exercise Detail Demo's edit sheet. The demo's Body part pills are ten samples: these are the app's muscles
/// (all-exercises plan, rule 8). The field's 16/600 has no token: `lead`, 15/600, as Edit session's fields.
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
            ExerciseFormLabel(text: "Counted by")
            SegmentSwitch(
                segments: ExerciseCounting.allCases.map { ($0.title, Optional($0)) },
                selection: $draft.counting,
                suggested: draft.libraryCounting)
            ExerciseFormHelper(line: draft.countingLine)
            ExerciseFormLabel(text: "Weight")
            SegmentSwitch(
                segments: ExerciseDraft.weights.map { ($0.title, Optional($0.value)) },
                selection: $draft.weight,
                suggested: draft.libraryWeight)
            ExerciseFormHelper(line: draft.weightLine)
            ExerciseFormLabel(text: "Lift type")
            SegmentSwitch(
                segments: [("Automatic", .automatic), ("Main lift", .mainLift), ("Accessory", .accessory)],
                selection: $draft.liftType)
            ExerciseFormHelper(text: typeLine)
            ExerciseFormLabel(text: "Progression step", aside: draft.noStep)
            if let stepLine = draft.stepLine {
                SegmentSwitch(segments: draft.steps.map { ($0.title, $0.value) }, selection: $draft.progressionStep)
                ExerciseFormHelper(text: stepLine)
            }
            ExerciseFormLabel(text: "Note")
            FormNoteField(
                id: Field.note, text: $draft.note, focus: $focus, look: .exerciseForm)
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
        .editFieldLook(isFocused: focus == .name || (nameAwaitsTyping && !takesFocusOnAppear), focusFill: .tonal)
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
                RowChevron(direction: .down)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
            .padding(.leading, FormMetric.menuLeading)
            .padding(.trailing, FormMetric.menuTrailing)
            .frame(height: FormMetric.menuHeight)
            .background(Tokens.Color.tonalFill, in: .capsule)
        }
    }
}

/// A field's label in the exercise form: 11/700 uppercase, 18 above (14 under the sheet's header above the first), 8
/// under.
/// Its aside, right-aligned in normal case, is the exercise form page's `.lab .aside` (11/600, `text-muted`).
struct ExerciseFormLabel: View {
    /// The demo's 14 under the header, less the room the sheet's header keeps under it.
    static let first: CGFloat = 14 - Tokens.Spacing.sheetHeaderBottom
    private static let others: CGFloat = 18
    private static let under: CGFloat = 8

    let text: String
    var top = Self.others
    var aside: String?

    var body: some View {
        HStack(spacing: 0) {
            Eyebrow(text: text)
            if let aside {
                Spacer(minLength: 0)
                Text(aside)
                    .font(Tokens.Typography.metricLabel)
                    .foregroundStyle(Tokens.Color.textMuted)
            }
        }
        .padding(.top, top)
        .padding(.bottom, Self.under)
    }
}

/// A helper line in the exercise form: 12/500 grey, 8 under what it explains; the library's value after it 12/600
/// (`footnote`) and a step brighter (the exercise form page's `.helper b`, `text-soft`).
struct ExerciseFormHelper: View {
    private static let top: CGFloat = 8

    let line: ExerciseFormLine

    init(text: String) { line = ExerciseFormLine(text) }

    init(line: ExerciseFormLine) { self.line = line }

    var body: some View {
        Text("\(line.text)\(value)")
            .font(Tokens.Typography.helper)
            .foregroundStyle(Tokens.Color.textSecondary)
            .padding(.top, Self.top)
    }

    private var value: Text {
        Text(line.value ?? "").font(Tokens.Typography.footnote).foregroundStyle(Tokens.Color.textSoft)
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
}
