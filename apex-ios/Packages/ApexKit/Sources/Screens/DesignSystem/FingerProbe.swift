import SwiftUI
import UIKit.UIGestureRecognizerSubclass

/// Says when a finger lands on a view, lifts, or leaves as a scroll does, and recognizes nothing: the view's own
/// tap and the scroll view around it go on as if it were not there. Inside a scroll view iOS reports a quick tap's
/// press only as the finger lifts; this sees the landing itself (`CardPressStyle`, `Core.PressShowing`).
/// Measured on the simulator (2026-11-30), with it on a card in Programs: the landing was reported at once, the
/// push started on the tap as before, and a drag that began on the card scrolled the list.
struct FingerProbe: UIGestureRecognizerRepresentable {
    let landed: () -> Void
    let lifted: () -> Void
    let left: () -> Void

    func makeUIGestureRecognizer(context: Context) -> Recognizer {
        let recognizer = Recognizer()
        recognizer.cancelsTouchesInView = false
        recognizer.delaysTouchesBegan = false
        recognizer.delaysTouchesEnded = false
        return recognizer
    }

    func updateUIGestureRecognizer(_ recognizer: Recognizer, context: Context) {
        recognizer.probe = self
    }

    final class Recognizer: UIGestureRecognizer {
        /// How far a finger moves before the touch is a scroll and not a tap: about where a scroll view starts
        /// to pan (UIKit's own, not a design measurement).
        private static let scrollDistance: CGFloat = 10

        /// Who to tell: the probe as SwiftUI last drew it.
        var probe: FingerProbe?
        /// The first finger to land, and where; a second finger on the card is not followed.
        private var finger: (touch: UITouch, start: CGPoint)?

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            guard finger == nil, let touch = touches.first else { return }
            finger = (touch, touch.location(in: nil))
            probe?.landed()
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let finger, touches.contains(finger.touch) else { return }
            let now = finger.touch.location(in: nil)
            if hypot(now.x - finger.start.x, now.y - finger.start.y) > Self.scrollDistance {
                probe?.left()
                state = .failed
            }
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let finger, touches.contains(finger.touch) else { return }
            probe?.lifted()
            state = .failed
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let finger, touches.contains(finger.touch) else { return }
            probe?.left()
            state = .failed
        }

        // It never recognizes, so it never prevents another recognizer, and none prevents it. Measured on the
        // simulator only for a tap and a scroll: a hold was not; Ben tried holds on the phone in the lab.
        override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool { false }
        override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool { false }

        override func reset() {
            finger = nil
        }
    }
}
