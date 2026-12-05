import SwiftUI

extension View {
    /// A note field's box: the demo's note field (`min-height:44px; padding:11px 12px; radius 10`) with the field
    /// look, kept clear of the keyboard, a tap anywhere in it focusing it. Edit session's note (`SessionNoteField`,
    /// with its icon) and a form's (`FormNoteField`, without) are both this box.
    func noteFieldBox<Key: Hashable>(id: Key, focus: FocusState<Key?>.Binding) -> some View {
        padding(.vertical, NoteFieldMetric.vertical)
            .padding(.horizontal, NoteFieldMetric.horizontal)
            .frame(minHeight: NoteFieldMetric.height)
            .editFieldLook(isFocused: focus.wrappedValue == id)
            .keyboardClearField(id)
            .contentShape(Rectangle())
            .onTapGesture { focus.wrappedValue = id }
    }
}

/// The note field's measurements, the demos' (`min-height:44px; padding:11px 12px`).
private enum NoteFieldMetric {
    static let height: CGFloat = 44
    static let vertical: CGFloat = 11
    static let horizontal: CGFloat = 12
}
