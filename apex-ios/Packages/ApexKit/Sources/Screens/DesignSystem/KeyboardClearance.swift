import SwiftUI
import UIKit

/// Keeps the field being typed in at least `Tokens.Spacing.keyboardClear` above the keyboard's bar: when a field
/// takes the keyboard, or the keyboard comes up or changes, and the field would sit closer than that, its scroll
/// view moves it up to there; a field already clear stays where it is. Put it on the content of a scroll view, and
/// mark each field with `keyboardClearField(_:)`.
/// Design: APEX README, "Forms and editing" › Keyboard (owner 2026-11-28, Run Explorations turn 13): "With a
/// keyboard up, a sheet's scrolling area ends at the top of the keyboard's bar, so the tapped field sits above it
/// with at least 24pt clear and everything below can be scrolled up into view."
struct KeyboardClearance<Key: Hashable>: ViewModifier {
    let focus: Key?

    @State private var fields = KeyboardFields()

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content
                .environment(\.keyboardFields, fields)
                .onChange(of: focus) { clear(proxy) }
                // After the keyboard is up, so the scroll view's visible area already ends at its bar.
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) {
                    fields.keyboardTop = ($0.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect)?.minY
                    clear(proxy)
                }
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { _ in
                    fields.keyboardTop = nil
                }
        }
    }

    private func clear(_ proxy: ScrollViewProxy) {
        guard let focus, let top = fields.keyboardTop, let frame = fields.frames[focus],
            frame.maxY + Tokens.Spacing.keyboardClear > top
        else { return }
        withAnimation(Tokens.Motion.quick) { proxy.scrollTo(focus, anchor: .bottom) }
    }
}

/// Where each marked field sits on screen, and where the keyboard's top is while it is up: what the clearance
/// reads. Not observed: a field moving never redraws anything.
@MainActor
final class KeyboardFields {
    var frames: [AnyHashable: CGRect] = [:]
    var keyboardTop: CGFloat?
}

extension EnvironmentValues {
    /// The clearance a field is inside, nil outside one.
    @Entry var keyboardFields: KeyboardFields?
}

/// A field `KeyboardClearance` keeps clear: its scroll target reaches `keyboardClear` below it, so scrolling it to
/// the bottom of the visible area leaves that much under it.
private struct KeyboardClearField<Key: Hashable>: ViewModifier {
    let key: Key
    @Environment(\.keyboardFields) private var fields

    func body(content: Content) -> some View {
        content
            .background(alignment: .top) {
                Color.clear.id(key).padding(.bottom, -Tokens.Spacing.keyboardClear)
            }
            .onGeometryChange(for: CGRect.self) {
                $0.frame(in: .global)
            } action: {
                fields?.frames[key] = $0
            }
    }
}

extension View {
    /// Keeps the field `focus` names clear of the keyboard (`KeyboardClearance`).
    func keyboardClearance<Key: Hashable>(_ focus: Key?) -> some View {
        modifier(KeyboardClearance(focus: focus))
    }

    /// Marks this field as `key` for the clearance around it.
    func keyboardClearField(_ key: some Hashable) -> some View {
        modifier(KeyboardClearField(key: key))
    }
}
