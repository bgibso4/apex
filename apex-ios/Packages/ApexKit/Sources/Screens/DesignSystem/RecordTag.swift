import SwiftUI

/// The PR tag: "PR" in moss on a moss pill, beside a set's reps and ahead of a closed card's tally (APEX README,
/// "Workout session, PRs"; the live demo's tag: 16 tall, 5 at the sides, 10/700, moss at 14%).
///
/// It keeps its place whether shown or not, so the row never shifts. Shown, it fades in 150 ms after the tick
/// has popped (motion-decisions w18, Locked: "fades in beside the reps (180ms), 150ms after the tick; nothing
/// else moves"); taken away, it goes at once (the demo's 100 ms).
struct RecordTag: View {
    let isShown: Bool

    /// Between a set's value and the tag beside it (the live demo's `gap:10px`).
    static let gap: CGFloat = 10

    private enum Metric {
        /// The demo's `padding:0 5px`.
        static let sidePadding: CGFloat = 5
    }

    var body: some View {
        Text("PR")
            .font(Tokens.Typography.recordTag)
            .foregroundStyle(Tokens.Color.moss)
            .padding(.horizontal, Metric.sidePadding)
            .frame(height: Tokens.Size.recordTag)
            .background(Tokens.Color.mossTag, in: Capsule())
            .fixedSize()
            .opacity(isShown ? 1 : 0)
            .animation(
                isShown ? Tokens.Motion.quick.delay(Tokens.Motion.Duration.recordTagDelay) : Tokens.Motion.recordTagOut,
                value: isShown)
    }
}
