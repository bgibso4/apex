import SwiftUI

/// A form's Note with no icon: "Add a note" in grey while empty, the text 15/400 white, wrapping as it grows. New and
/// Edit exercise's Note, and Log a run's.
/// Design: the All Exercises Demo's note and the Run Demo's (design/export/app/exercises.dc.html, run.dc.html:
/// `font-size:15px`, no icon; its box `noteFieldBox`; Edit session's has one, `SessionNoteField`).
struct FormNoteField<Key: Hashable>: View {
    let id: Key
    @Binding var text: String
    let focus: FocusState<Key?>.Binding

    var body: some View {
        TextField(
            "Note",
            text: $text,
            prompt: Text("Add a note").foregroundStyle(Tokens.Color.textMuted),
            axis: .vertical
        )
        .focused(focus, equals: id)
        .font(Tokens.Typography.formNote)
        .foregroundStyle(Tokens.Color.text)
        .noteFieldBox(id: id, focus: focus)
        .keyboardClearField(id)
    }
}
