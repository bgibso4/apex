import SwiftUI

extension View {
    /// A part of a story that plays as its screen arrives (Workout complete's: motion-decisions w19, Locked): it
    /// rises in (12 pt, 420 ms) `delay` after `hasArrived`, or is in place at once once the story was skipped (the
    /// live demo's `sumRise`). Put the skip on the content too (`.id(skipped)`), so what was still playing is drawn
    /// again where it ends.
    func story(_ delay: TimeInterval, when hasArrived: Bool, skipped: Bool) -> some View {
        opacity(hasArrived ? 1 : 0)
            .offset(y: hasArrived ? 0 : Tokens.Motion.Distance.rise)
            .animation(skipped ? nil : Tokens.Motion.rise.delay(delay), value: hasArrived)
    }

    /// A row of the story's list, the `index`th: it rises 14 pt over 520 ms on its softer curve, from
    /// `motion.duration.story-record-rows-delay` and each `story-record-stagger` after the one before (the live
    /// demo's `sumRow`: Workout complete's PRs, "one at a time").
    func storyRow(_ index: Int, when hasArrived: Bool, skipped: Bool) -> some View {
        let delay =
            Tokens.Motion.Duration.storyRecordRowsDelay + Double(index) * Tokens.Motion.Duration.storyRecordStagger
        return opacity(hasArrived ? 1 : 0)
            .offset(y: hasArrived ? 0 : Tokens.Motion.Distance.recordRise)
            .animation(skipped ? nil : Tokens.Motion.recordRise.delay(delay), value: hasArrived)
    }
}
