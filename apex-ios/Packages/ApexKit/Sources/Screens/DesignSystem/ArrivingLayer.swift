import SwiftUI

/// A layer over the whole app takes no touch until it has come in: a tap that lands while it is still arriving is
/// taken and does nothing, neither the layer's nor what it covers.
///
/// Why: a view is in the tree, and takes touches, from the moment it is inserted, though its transition draws it
/// later. The Program review's layer is inserted at Done (or Replay the story) and its ground comes in after
/// `review-ground-delay` (0.16 s) over `review-ground-in` (0.26 s): a second tap on Done went to the frames' right
/// half and moved the story on from a frame never seen (issue 352; proved with the delay stretched to 3 s, where a
/// tap 0.96 s after Replay the story moved it to its second frame). What it covers is no place for that tap either:
/// Done has already shown the Workout tab's day under it.
///
/// Combine it with the layer's own way in, under the way in's animation, so it counts the same time:
/// `.opacity.combined(with: .arrivingLayer).animation(…)`. Leaving is `leavingLayer`'s.
extension AnyTransition {
    static var arrivingLayer: AnyTransition {
        .modifier(active: ArrivingLayer(arrived: 0), identity: ArrivingLayer(arrived: 1))
    }
}

/// How far the layer has come in, 0 to 1. Animatable, so it follows the way in frame by frame, its delay included,
/// where a plain value would be at its end from the first frame. Until 1, a clear cover over the layer takes the
/// touch. The cover is always there and only stops taking touches: inserted and removed, it went out through a
/// transition under the way in's animation, delay and all, and took touches for that long again.
private struct ArrivingLayer: ViewModifier, Animatable {
    var arrived: Double

    var animatableData: Double {
        get { arrived }
        set { arrived = newValue }
    }

    func body(content: Content) -> some View {
        content.overlay {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {}
                .allowsHitTesting(arrived < 1)
                .ignoresSafeArea()
        }
    }
}
