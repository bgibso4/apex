import SwiftUI

extension View {
    /// Rises into place as its screen arrives: from 12 pt below, fading in, each `order` 55 ms after the one
    /// before. A chart inside it starts to grow once the rise is under way.
    /// Design: APEX README, Program screens motion ("Programs' labels and cards rise in on arrival (12px, 420ms,
    /// 55ms apart)"); motion-decisions p5 ("their week bars grow in after") and Home turn 30 for the curve.
    func risesIn(order: Int) -> some View {
        let delay = Double(order) * Tokens.Motion.Duration.riseStagger
        return Arrives { hasArrived in
            self
                .opacity(hasArrived ? 1 : 0)
                .offset(y: hasArrived ? 0 : Tokens.Motion.Distance.rise)
                .animation(Tokens.Motion.rise.delay(delay), value: hasArrived)
        }
        .environment(\.arrivalDelay, delay + Tokens.Motion.Duration.barsAfterRise)
    }
}
