import SwiftUI

extension View {
    /// A point of moss light that runs one lap around a card's edge, once, as Workout complete arrives: from
    /// `motion.duration.story-edge-delay` after `hasArrived`, over `motion.animation.edge-light`. It fades in over
    /// the lap's first 8% and out over its last 12%, so before and after it nothing shows: a picture, taken with
    /// the screen arrived, has no light in it.
    /// Design: APEX README, Glow ("when Workout complete arrives, a point of moss light runs one lap around the
    /// earned card's edge, once (1.5s)"); motion-decisions w19, D (Locked); the live demo's `edgeSpin`.
    func edgeLight(when hasArrived: Bool) -> some View {
        overlay {
            EdgeLap(progress: hasArrived ? 1 : 0)
                .animation(Tokens.Motion.edgeLight.delay(Tokens.Motion.Duration.storyEdgeDelay), value: hasArrived)
                .allowsHitTesting(false)
        }
    }
}

/// The light at one point of its lap: 0 before it starts, 1 once round.
private struct EdgeLap: View, Animatable {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    private enum Metric {
        /// The demo's ring: 2 px over the card's 1 px border and the pixel inside it.
        static let width: CGFloat = 2
        /// The demo's `edgeSpin` keyframes: in by 8% of the lap, out from 88%.
        static let fadeIn = 0.08
        static let fadeOut = 0.88
        /// The demo's conic gradient, in parts of a turn: clear to 240°, a faint tail at 270°, the light at 345°.
        static let tailStart = 240.0 / 360
        static let tail = 270.0 / 360
        static let head = 345.0 / 360
        static let tailOpacity = 0.15
    }

    private var opacity: Double {
        if progress <= 0 || progress >= 1 { return 0 }
        if progress < Metric.fadeIn { return progress / Metric.fadeIn }
        if progress > Metric.fadeOut { return (1 - progress) / (1 - Metric.fadeOut) }
        return 1
    }

    var body: some View {
        RoundedRectangle(cornerRadius: Tokens.Radius.card)
            .strokeBorder(
                AngularGradient(
                    stops: [
                        .init(color: .clear, location: Metric.tailStart),
                        .init(color: Tokens.Color.moss.opacity(Metric.tailOpacity), location: Metric.tail),
                        .init(color: Tokens.Color.edgeLight, location: Metric.head),
                        .init(color: .clear, location: 1),
                    ],
                    center: .center,
                    // CSS's conic gradient starts at the top; SwiftUI's at the right.
                    angle: .degrees(progress * 360 - 90)
                ),
                lineWidth: Metric.width
            )
            .opacity(opacity)
    }
}
