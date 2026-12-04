import SwiftUI
import UIKit

/// How the keyboard goes away besides Done, everywhere at once: a tap anywhere that is not a field ends typing (a tap
/// on a button still does what the button does), and dragging a scroll view takes the keyboard down with it, as the
/// system does. A field is a text field, or anything marked `keepsTyping()`: every `keyboardClearField` (Log a run's
/// number cells, a note's padding), the keyboard's bar, and a control that types into the field (the note's chips).
/// Put it once, on the app's root: sheets share its window and its environment.
/// Ben's phone, 2026-12-03: "tapping anywhere on the screen except the text box itself does nothing. Tapping away
/// should also close the text box or close the keyboard. Seems like that's happening for every keyboard right now."
struct KeyboardDismissal: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollDismissesKeyboard(.interactively)
            .background { TapAwayInstaller().allowsHitTesting(false) }
    }
}

/// Adds one `TapAway` to the window it lands in.
private struct TapAwayInstaller: UIViewRepresentable {
    func makeUIView(context: Context) -> InstallerView { InstallerView() }
    func updateUIView(_ uiView: InstallerView, context: Context) {}

    final class InstallerView: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let window, !(window.gestureRecognizers ?? []).contains(where: { $0 is TapAway }) else { return }
            window.addGestureRecognizer(TapAway())
        }
    }
}

/// A tap on the window outside any field ends typing. It takes no touch from what was tapped and delays none, so
/// buttons, rows and scrolling work as before. What keeps typing is looked for when the tap lands, on the screen in
/// front (the top presented sheet, else the app), so a page under a sheet or one that has gone counts for nothing.
private final class TapAway: UITapGestureRecognizer, UIGestureRecognizerDelegate {
    init() {
        super.init(target: nil, action: nil)
        addTarget(self, action: #selector(tapped))
        cancelsTouchesInView = false
        delaysTouchesEnded = false
        delegate = self
    }

    @objc private func tapped() {
        view?.endEditing(true)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        let inField = sequence(first: touch.view, next: { $0?.superview })
            .contains { $0 is UITextField || $0 is UITextView }
        guard !inField, var front = view?.window?.rootViewController else { return false }
        while let presented = front.presentedViewController { front = presented }
        // An alert's own fields type until its buttons close it.
        guard !(front is UIAlertController), let screen = front.view else { return false }
        let point = touch.location(in: screen)
        return !Self.markers(in: screen).contains { Self.shown(of: $0, in: screen).contains(point) }
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool { true }

    /// Where a marker can be seen: its frame within the scroll view it is in, so a field scrolled under a header or a
    /// bar counts for nothing there.
    private static func shown(of marker: UIView, in screen: UIView) -> CGRect {
        let area = marker.convert(marker.bounds, to: screen)
        var ancestor = marker.superview
        while let view = ancestor {
            if let scrollView = view as? UIScrollView {
                return area.intersection(scrollView.convert(scrollView.bounds, to: screen))
            }
            ancestor = view.superview
        }
        return area
    }

    private static func markers(in view: UIView) -> [KeepsTypingMarker.MarkerView] {
        view.subviews.flatMap { subview in
            guard !subview.isHidden else { return [KeepsTypingMarker.MarkerView]() }
            return (subview as? KeepsTypingMarker.MarkerView).map { [$0] } ?? markers(in: subview)
        }
    }
}

/// An unseen view the size of what keeps typing, which `TapAway` finds when a tap lands.
private struct KeepsTypingMarker: UIViewRepresentable {
    func makeUIView(context: Context) -> MarkerView { MarkerView() }
    func updateUIView(_ uiView: MarkerView, context: Context) {}

    final class MarkerView: UIView {}
}

extension View {
    /// A tap on this does not put the keyboard away (`KeyboardDismissal`).
    func keepsTyping() -> some View {
        background { KeepsTypingMarker().allowsHitTesting(false) }
    }

    /// Tapping away from a field, or dragging the page, puts the keyboard away (`KeyboardDismissal`).
    func keyboardDismissal() -> some View { modifier(KeyboardDismissal()) }
}
