import SwiftUI

extension View {
    /// Rises into place as its screen arrives: from 12 pt below, fading in, each `order` 55 ms after the one
    /// before.
    /// Design: APEX README, Program screens motion ("Programs' labels and cards rise in on arrival (12px, 420ms,
    /// 55ms apart)"); motion-decisions Home turn 30 for the curve.
    func risesIn(order: Int) -> some View {
        let delay = Double(order) * Tokens.Motion.Duration.riseStagger
        return Arrives { hasArrived in
            // The animation is for these two alone: whatever else changes inside as the screen arrives (a card
            // read again) is not drawn out over the rise.
            self.animation(Tokens.Motion.rise.delay(delay)) { content in
                content
                    .opacity(hasArrived ? 1 : 0)
                    .offset(y: hasArrived ? 0 : Tokens.Motion.Distance.rise)
            }
        }
    }
}
