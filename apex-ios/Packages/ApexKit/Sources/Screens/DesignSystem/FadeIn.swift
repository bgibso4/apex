import SwiftUI

extension View {
    /// Fades the view in each time `trigger` changes: it is at once clear, then comes in over 240 ms, or by its own
    /// `fade` (the Run tab's Last run: 300 ms, motion u3 and u4). What it replaces is gone at once, even inside an
    /// animated change, which would otherwise cross the two (Ben, 2026-12-03: "clear the outgoing one and just fade
    /// in the new one").
    /// Design: APEX README, Program screens motion ("Home's top card fades in when the program's state changes
    /// (240ms)"); motion-decisions turn 5, p3 ("as Calendar's day card").
    func fadesIn(on trigger: some Equatable, by fade: Animation = Tokens.Motion.contentSwap) -> some View {
        animation(nil, value: trigger).phaseAnimator([false, true], trigger: trigger) { content, isClear in
            content.opacity(isClear ? 0 : 1)
        } animation: { isClear in
            // Clear in no time, then in with the fade.
            isClear ? nil : fade
        }
    }
}
