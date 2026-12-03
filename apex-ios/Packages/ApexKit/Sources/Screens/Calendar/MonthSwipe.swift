import SwiftUI
import UIKit

/// The month card's horizontal drag (calendar-decisions: a swipe flips the month), a UIKit pan so it can hold the page's
/// back swipe off: since iOS 26 a navigation stack pops on a drag to the right anywhere on its content
/// (`interactiveContentPopGestureRecognizer`), and a SwiftUI `DragGesture` lost that drag to it, so a swipe to the
/// right left Calendar for Home (Ben, 2026-12-03, on the phone: "when I go to slide back, it tries to just slide back
/// to the home screen"). The content pop waits for this pan to fail, which it does at once on a drag that starts more
/// up and down than across; the edge's own back swipe (`interactivePopGestureRecognizer`) is another recogniser and
/// is untouched. `ended` gets the drag's width once the finger lifts, when it was more across than up and down.
struct MonthSwipe: UIGestureRecognizerRepresentable {
    let ended: (_ width: CGFloat, _ height: CGFloat) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        guard recognizer.state == .ended else { return }
        let drag = recognizer.translation(in: recognizer.view)
        ended(drag.x, drag.y)
    }

    /// Begins only on a drag more across than up and down, so the page still scrolls from the card; the page's content
    /// pop must wait for it to fail.
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y)
        }

        func gestureRecognizer(
            _ recognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer
        ) -> Bool {
            other === navigationController(of: recognizer.view)?.interactiveContentPopGestureRecognizer
        }

        private func navigationController(of view: UIView?) -> UINavigationController? {
            var responder: UIResponder? = view
            while let next = responder {
                if let navigation = next as? UINavigationController { return navigation }
                responder = next.next
            }
            return nil
        }
    }
}
