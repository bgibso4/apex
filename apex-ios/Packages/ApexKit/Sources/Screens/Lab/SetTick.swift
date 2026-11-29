#if DEBUG
    import SwiftUI

    /// A set's tick, as the Workout session draws it: a grey ring that fills moss while the whole circle pops, and a
    /// dark check that fades in.
    /// Design: APEX README, "Workout session, set ticks" (a 28 px circle in a 44 pt tap area); motion-decisions w1
    /// (the fill takes the quick timing) and w4 (unticking fades, no pop). The pop is the demos' `tickPop`, which Ben
    /// picked on the phone over the check scaling in alone (design/README.md, "Decided on the phone").
    /// The ring is the demo's 1.5 px. Its grey (#3A3D45) has no token yet, so the lab draws the nearest one.
    struct SetTick: View {
        let isTicked: Bool
        let toggle: () -> Void

        private static let diameter: CGFloat = 28
        private static let ringWidth: CGFloat = 1.5

        var body: some View {
            Button(action: toggle) {
                ZStack {
                    Circle().strokeBorder(Tokens.Color.borderTop, lineWidth: Self.ringWidth)
                    Circle().fill(Tokens.Color.moss).opacity(isTicked ? 1 : 0)
                    if isTicked {
                        Image(systemName: "checkmark")
                            .font(Tokens.Typography.cardName)
                            .foregroundStyle(Tokens.Color.onAccent)
                            .transition(.opacity.animation(Tokens.Motion.quick))
                    }
                }
                .frame(width: Self.diameter, height: Self.diameter)
                .keyframeAnimator(initialValue: 1, trigger: isTicked) { circle, scale in
                    circle.scaleEffect(isTicked ? scale : 1)
                } keyframes: { _ in
                    MoveKeyframe(Tokens.Motion.Scale.tickPopStart)
                    CubicKeyframe(Tokens.Motion.Scale.tickPopPeak, duration: Tokens.Motion.Duration.tickPopRise)
                    CubicKeyframe(1, duration: Tokens.Motion.Duration.tickPopSettle)
                }
                .frame(width: Tokens.Size.tapTarget, height: Tokens.Size.tapTarget)
                .contentShape(.rect)
                .animation(Tokens.Motion.quick, value: isTicked)
            }
            .buttonStyle(.plain)
        }
    }
#endif
