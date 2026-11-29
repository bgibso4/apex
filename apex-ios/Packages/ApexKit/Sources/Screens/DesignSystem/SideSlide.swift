import SwiftUI

extension View {
    /// Brings the view in from `edge` each time `trigger` changes: it is at once 28 pt out to that side and clear,
    /// then slides to its place as it fades in. What it replaces is gone at once.
    /// Design: APEX README, Motion ("slide by direction, 28px, 260ms") and Program screens motion ("Weeks |
    /// Progression brings the new content 28px in from the side you move toward").
    func slidesIn(from edge: HorizontalEdge, on trigger: some Equatable) -> some View {
        let distance = edge == .trailing ? Tokens.Motion.Distance.sideSlide : -Tokens.Motion.Distance.sideSlide
        return phaseAnimator([false, true], trigger: trigger) { content, isOut in
            content
                .offset(x: isOut ? distance : 0)
                .opacity(isOut ? 0 : 1)
        } animation: { isOut in
            // Out to the side in no time, then in with the slide.
            isOut ? nil : Tokens.Motion.sideSlide
        }
    }
}
