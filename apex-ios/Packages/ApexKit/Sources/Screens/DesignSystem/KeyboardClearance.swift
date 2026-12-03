import Core
import SwiftUI
import UIKit

/// Keeps the field being typed in at least `Tokens.Spacing.keyboardClear` above the keyboard's bar: while the keyboard
/// is up, whenever the field would sit closer than that, its scroll view moves it up to there (`KeyboardClearing`
/// decides when); a field already clear stays where it is. Put it on the content of a scroll view, and mark each
/// field with `keyboardClearField(_:)`.
/// The line is the bottom of what the scroll view shows, which with the keyboard up is the top of our bar
/// (`KeyboardBar`, inset at the bottom of the page or sheet), so the frame iOS reports for the keyboard is not used.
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
                .onChange(of: focus, initial: true) {
                    fields.proxy = proxy
                    fields.focus(on: focus.map(AnyHashable.init))
                }
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
                    fields.keyboardCameUp()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { _ in
                    fields.keyboardWentDown()
                }
        }
    }
}

/// Where each marked field sits, with the bottom of what its scroll view shows, which field has the keyboard and
/// whether it is up; it scrolls the focused field clear whenever `KeyboardClearing` says so. Not observed: a field
/// moving never redraws anything.
@MainActor
final class KeyboardFields {
    /// A field's bottom and the bottom of what its scroll view shows, on screen.
    nonisolated struct Place: Equatable {
        let bottom: Double
        let visibleBottom: Double
    }

    var proxy: ScrollViewProxy?
    private var places: [AnyHashable: Place] = [:]
    private var focus: AnyHashable?
    private var keyboardUp = false
    private var clearing = KeyboardClearing(gap: Tokens.Spacing.keyboardClear)

    func focus(on key: AnyHashable?) {
        focus = key
        clearing.reset()
        clear()
    }

    func keyboardCameUp() {
        keyboardUp = true
        clear()
    }

    func keyboardWentDown() {
        keyboardUp = false
        clearing.reset()
    }

    func place(_ key: AnyHashable, at place: Place) {
        places[key] = place
        if key == focus { clear() }
    }

    private func clear() {
        guard keyboardUp, let focus, let proxy, let place = places[focus],
            clearing.scrolls(fieldBottom: place.bottom, visibleBottom: place.visibleBottom)
        else { return }
        let round = clearing.round
        withAnimation(Tokens.Motion.quick) {
            proxy.scrollTo(focus, anchor: .bottom)
        } completion: { [weak self] in
            guard let self, clearing.scrollEnded(in: round) else { return }
            clear()
        }
    }
}

extension EnvironmentValues {
    /// The clearance a field is inside, nil outside one.
    @Entry var keyboardFields: KeyboardFields?
}

/// A field `KeyboardClearance` keeps clear, and a tap on it does not put the keyboard away: its scroll target reaches `keyboardClear` below it, so scrolling it to
/// the bottom of the visible area leaves that much under it.
private struct KeyboardClearField<Key: Hashable>: ViewModifier {
    let key: Key
    @Environment(\.keyboardFields) private var fields

    func body(content: Content) -> some View {
        content
            .keepsTyping()
            .background(alignment: .top) {
                Color.clear.id(key).padding(.bottom, -Tokens.Spacing.keyboardClear)
            }
            .onGeometryChange(for: KeyboardFields.Place.self) {
                let frame = $0.frame(in: .global)
                // What the scroll view shows, in the field's own space; none outside a scroll view.
                let shown = $0.bounds(of: .scrollView(axis: .vertical))
                return KeyboardFields.Place(
                    bottom: frame.maxY, visibleBottom: shown.map { frame.minY + $0.maxY } ?? .infinity)
            } action: {
                fields?.place(key, at: $0)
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
