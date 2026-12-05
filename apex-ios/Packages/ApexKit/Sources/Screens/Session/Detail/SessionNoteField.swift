import SwiftUI

/// A note in Edit session: the note's row as a field, "Add a note" in grey while empty, on the keyboard (the Note
/// field under When, and each exercise's closing its card). It wraps as it grows. Log a run's Note has no icon, and
/// an exercise's has one only once written: `FormNoteField`.
/// Design: the demo's note field, its box `noteFieldBox`.
struct SessionNoteField<Key: Hashable>: View {
    let id: Key
    @Binding var text: String
    let focus: FocusState<Key?>.Binding

    var body: some View {
        NoteLine {
            TextField(
                "Note", text: $text, prompt: Text("Add a note").foregroundStyle(Tokens.Color.textMuted), axis: .vertical
            )
            .focused(focus, equals: id)
            .foregroundStyle(Tokens.Color.text)
        }
        .noteFieldBox(id: id, focus: focus, focusFill: .accentTint)
        .keyboardClearField(id)
    }
}
