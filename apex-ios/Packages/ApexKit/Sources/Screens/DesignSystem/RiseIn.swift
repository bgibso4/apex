import SwiftUI

extension View {
    /// Rises into place as its screen arrives: from 12 pt below, fading in, each `order` 55 ms after the one
    /// before.
    /// Design: APEX README, Program screens motion ("Programs' labels and cards rise in on arrival (12px, 420ms,
    /// 55ms apart)"); motion-decisions Home turn 30 for the curve.
    func risesIn(order: Int) -> some View {
        Arrives { hasArrived in
            rises(order: order, when: hasArrived)
        }
    }

    /// The same rise, for a screen that arrives as one: `hasArrived` is its own `Arrives`. A view put on such a
    /// screen after it has arrived (Home's cards for a program started later) is then in place at once, where one
    /// with an arrival of its own would rise in whenever it was inserted.
    func rises(order: Int, when hasArrived: Bool) -> some View {
        // The animation is for these two alone: whatever else changes inside as the screen arrives (a card read
        // again) is not drawn out over the rise.
        animation(Tokens.Motion.rise.delay(Double(order) * Tokens.Motion.Duration.riseStagger)) { content in
            content
                .opacity(hasArrived ? 1 : 0)
                .offset(y: hasArrived ? 0 : Tokens.Motion.Distance.rise)
        }
    }
}
