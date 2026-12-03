import ScreenModels
import SwiftUI

/// A frame's hero, counting up from 0 as the frame arrives (r3): 700 ms on the cubic ease-out, a whole number each
/// frame, then the hero as written. With the app's animations off it has counted from the start, so a picture shows
/// the hero.
struct ReviewCount: View {
    let story: ProgramReview.Story

    var body: some View {
        Arrives { hasArrived in
            Counted(story: story, fraction: hasArrived ? 1 : 0)
                .animation(Tokens.Motion.reviewCount, value: hasArrived)
        }
    }
}

/// The hero at one point of its count: 0 before it starts, 1 once counted.
private struct Counted: View, Animatable {
    let story: ProgramReview.Story
    var fraction: Double

    var animatableData: Double {
        get { fraction }
        set { fraction = newValue }
    }

    var body: some View {
        Text(story.hero(counted: fraction))
    }
}
