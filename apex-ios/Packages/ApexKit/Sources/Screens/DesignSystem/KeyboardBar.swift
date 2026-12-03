import SwiftUI

/// The bar above the keys: previous and next through `order`, the field's name, and Done, which puts the keyboard
/// away. The arrows are left out when there is one field. SwiftUI's own keyboard toolbar.
/// Design: APEX README, "Forms and editing" › Keyboard (owner 2026-11-09): "The bar above the keys (previous, next,
/// field name, Done) is the standard SwiftUI keyboard toolbar."
struct KeyboardBar<Key: Hashable>: ViewModifier {
    let focus: FocusState<Key?>.Binding
    /// Every field in the order the arrows walk them.
    let order: [Key]
    /// The name the bar shows for a field.
    let name: (Key) -> String

    func body(content: Content) -> some View {
        content.toolbar {
            // Only while one of its own fields has the keyboard: a screen's bar would otherwise show over a sheet's.
            if focus.wrappedValue != nil {
                ToolbarItemGroup(placement: .keyboard) { items }
            }
        }
    }

    @ViewBuilder
    private var items: some View {
        if order.count > 1 {
            Button("Previous", systemImage: "chevron.up") { step(by: -1) }
                .disabled(order.first == focus.wrappedValue)
            Button("Next", systemImage: "chevron.down") { step(by: 1) }
                .disabled(order.last == focus.wrappedValue)
        }
        KeyboardBarEnd(name: focus.wrappedValue.map(name)) { focus.wrappedValue = nil }
    }

    private func step(by offset: Int) {
        guard let field = focus.wrappedValue, let index = order.firstIndex(of: field),
            order.indices.contains(index + offset)
        else { return }
        focus.wrappedValue = order[index + offset]
    }
}

/// The bar's field name, centred, and Done.
private struct KeyboardBarEnd: View {
    let name: String?
    let done: () -> Void

    var body: some View {
        Spacer()
        if let name {
            Text(name)
                .font(Tokens.Typography.value)
                .foregroundStyle(Tokens.Color.textSecondary)
        }
        Spacer()
        Button("Done", action: done)
    }
}

extension View {
    /// The keyboard's bar for a sheet's one field: its name and Done.
    func keyboardBar(_ typing: FocusState<Bool>.Binding, name: String) -> some View {
        toolbar {
            if typing.wrappedValue {
                ToolbarItemGroup(placement: .keyboard) { KeyboardBarEnd(name: name) { typing.wrappedValue = false } }
            }
        }
    }

    /// The keyboard's bar for the fields `focus` moves through, in `order`, each shown by `name`.
    func keyboardBar<Key: Hashable>(
        _ focus: FocusState<Key?>.Binding, order: [Key], name: @escaping (Key) -> String
    ) -> some View {
        modifier(KeyboardBar(focus: focus, order: order, name: name))
    }
}
