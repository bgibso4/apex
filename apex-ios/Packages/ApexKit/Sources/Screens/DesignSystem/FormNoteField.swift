import SwiftUI

/// A form's Note: "Add a note" in grey while empty, the text 15/400 white, wrapping as it grows. Log a run's, and New
/// and Edit exercise's, which once written is drawn as Edit session's note: the lines icon, the text 14 (`NoteLine`).
/// Design: the Run Demo's note (run.dc.html: `font-size:15px;line-height:1.35`, the type `form-note`, no icon, the
/// accent tint while typed in) and the exercise demos' (exercises.dc.html: empty, 15, no icon; exercise.dc.html:
/// filled, the icon, `#EDEEF0` 14 at line-height 1.45; both the tonal fill while typed in); its box `noteFieldBox`.
/// Each font carries its own line spacing, set here on the field, so it wins over `NoteLine`'s.
struct FormNoteField<Key: Hashable>: View {
    let id: Key
    @Binding var text: String
    let focus: FocusState<Key?>.Binding
    let look: Look

    /// Whose note it is: the two demos draw it differently.
    enum Look {
        /// Log a run's: plain, the accent tint while typed in.
        case run
        /// New and Edit exercise's: a note line once written, the tonal fill while typed in.
        case exerciseForm
    }

    private var drawsLines: Bool { look == .exerciseForm && !text.isEmpty }

    var body: some View {
        NoteLine(showsIcon: drawsLines) {
            TextField(
                "Note",
                text: $text,
                prompt: Text("Add a note").foregroundStyle(Tokens.Color.textMuted),
                axis: .vertical
            )
            .focused(focus, equals: id)
            .font(drawsLines ? Tokens.Typography.field : Tokens.Typography.formNote)
            .lineSpacing(drawsLines ? Tokens.Typography.fieldLineSpacing : Tokens.Typography.formNoteLineSpacing)
            .foregroundStyle(Tokens.Color.text)
        }
        .noteFieldBox(id: id, focus: focus, focusFill: look == .run ? .accentTint : .tonal)
        .keyboardClearField(id)
    }
}
