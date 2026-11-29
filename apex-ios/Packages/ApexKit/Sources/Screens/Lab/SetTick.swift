#if DEBUG
    import SwiftUI

    /// A set's tick, as the Workout session draws it: a grey ring that fills moss, and a dark check that pops in.
    /// Design: APEX README, "Workout session, set ticks" (a 28 px circle in a 44 pt tap area); motion-decisions w1
    /// (the fill takes the quick timing, the check pops in with the snappy one) and w4 (unticking fades, no pop).
    /// The ring is the demo's 1.5 px. Its grey (#3A3D45) has no token yet, so the lab draws the nearest one.
    struct SetTick: View {
        /// The ways the tick can arrive, to compare on the phone.
        enum Pop: String, CaseIterable {
            /// The check alone scales in from nothing with the snappy spring: how the lab first read m10.
            case check = "Check pops"
            /// The whole circle swells and settles, as the demos draw it.
            case circle = "Circle pops"
        }

        let isTicked: Bool
        let pop: Pop
        /// The snappy spring's bounce on trial. Only `Pop.check` uses it.
        let bounce: Double
        let toggle: () -> Void

        private static let diameter: CGFloat = 28
        private static let ringWidth: CGFloat = 1.5

        /// The demos' pop: `tickPop` in design/export/Workout Session Demo.dc.html takes the circle from 84% of its
        /// size to 114% by 55% of its 320 ms, then back to 100%. No token holds these yet: they become one if Ben
        /// picks this pop.
        private static let circlePopStart: CGFloat = 0.84
        private static let circlePopPeak: CGFloat = 1.14
        private static let circlePopRise: TimeInterval = 0.176
        private static let circlePopSettle: TimeInterval = 0.144

        var body: some View {
            Button(action: toggle) {
                ZStack {
                    Circle().strokeBorder(Tokens.Color.borderTop, lineWidth: Self.ringWidth)
                    Circle().fill(Tokens.Color.moss).opacity(isTicked ? 1 : 0)
                    if isTicked {
                        Image(systemName: "checkmark")
                            .font(Tokens.Typography.cardName)
                            .foregroundStyle(Tokens.Color.onAccent)
                            .transition(checkTransition)
                    }
                }
                .frame(width: Self.diameter, height: Self.diameter)
                .keyframeAnimator(initialValue: 1, trigger: isTicked) { circle, scale in
                    circle.scaleEffect(pop == .circle && isTicked ? scale : 1)
                } keyframes: { _ in
                    MoveKeyframe(Self.circlePopStart)
                    CubicKeyframe(Self.circlePopPeak, duration: Self.circlePopRise)
                    CubicKeyframe(1, duration: Self.circlePopSettle)
                }
                .frame(width: Tokens.Size.tapTarget, height: Tokens.Size.tapTarget)
                .contentShape(.rect)
                .animation(Tokens.Motion.quick, value: isTicked)
            }
            .buttonStyle(.plain)
        }

        /// Unticking fades in both (w4). Ticking: the check scales in on its own, or fades in while the circle pops.
        private var checkTransition: AnyTransition {
            let fade = AnyTransition.opacity.animation(Tokens.Motion.quick)
            return switch pop {
            case .check: .asymmetric(insertion: .scale.animation(Tokens.Motion.snappy(bounce: bounce)), removal: fade)
            case .circle: fade
            }
        }
    }
#endif
