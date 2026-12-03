import SwiftUI

/// A note in Edit session: the note's row as a field, "Add a note" in grey while empty, on the keyboard (the Note
/// field under When, and each exercise's closing its card). It wraps as it grows.
/// Design: the demo's note field (`min-height:44px; padding:11px 12px; radius 10`, the field look of the numbers).
struct SessionNoteField: View {
    let id: SessionEditField.Key
    @Binding var text: String
    let focus: FocusState<SessionEditField.Key?>.Binding

    private enum Metric {
        static let height: CGFloat = 44
        static let vertical: CGFloat = 11
        static let horizontal: CGFloat = 12
    }

    var body: some View {
        SessionNoteLine {
            TextField(
                "Note", text: $text, prompt: Text("Add a note").foregroundStyle(Tokens.Color.textMuted), axis: .vertical
            )
            .focused(focus, equals: id)
            .foregroundStyle(Tokens.Color.text)
        }
        .padding(.vertical, Metric.vertical)
        .padding(.horizontal, Metric.horizontal)
        .frame(minHeight: Metric.height)
        .editFieldLook(isFocused: focus.wrappedValue == id)
        .keyboardClearField(id)
        .contentShape(Rectangle())
        .onTapGesture { focus.wrappedValue = id }
    }
}
