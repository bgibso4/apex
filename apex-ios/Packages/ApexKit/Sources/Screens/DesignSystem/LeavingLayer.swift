import SwiftUI

/// A layer over the whole app takes no touch from the moment it starts to leave: what it leaves for is live under
/// it at once, and a finger on that is never caught by the layer fading over it.
///
/// Why: View program summary closes the Program review on Home with the summary pushed, and the review's layer fades
/// out over it. SwiftUI keeps a view that leaves through a transition until the transition's end, which the main
/// thread marks: on a busy phone that is later than the fade is seen to end. Until then the clear layer took the
/// touch, and its left half is the review's "back a frame", where the summary's Back sits: Back did nothing
/// (issue 302's gate of pull request 349, 2026-12-04; proved with a 4 s fade, which failed the review's journey on a
/// calm Mac and passed with this).
///
/// Combine it with the layer's own way out: `.asymmetric(insertion: …, removal: .opacity.combined(with: .leavingLayer))`.
/// Arriving it changes nothing: the layer takes touches as before.
extension AnyTransition {
    static var leavingLayer: AnyTransition {
        .modifier(active: LeavingLayer(isLeaving: true), identity: LeavingLayer(isLeaving: false))
    }
}

/// The transition's two ends: a layer in place takes touches, one leaving takes none. Not animatable, so a layer
/// that starts to leave stops taking them at once.
private struct LeavingLayer: ViewModifier {
    let isLeaving: Bool

    func body(content: Content) -> some View {
        content.allowsHitTesting(!isLeaving)
    }
}
