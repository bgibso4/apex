import SwiftUI

/// A set's tick, and a protocol's: a round control at the end of a row. A grey ring when it can be logged, an
/// accent ring with a faint tint on the next set to log, a moss fill with a dark check once logged; ticking pops
/// the whole circle.
/// Design: APEX README, "Workout session, set ticks" (a 28 px circle in a 44 pt tap area); the live demo's ring
/// widths (1.5 px grey, 2 px accent) and its 14% accent tint, drawn as the system's 10% (`accent-tint`, as today's
/// ring on the strip); motion-decisions w1 (the fill takes the quick timing) and w4 (unticking fades, no pop). The
/// pop is the demos' `tickPop`, which Ben picked on the phone (design/README.md, "Decided on the phone").
/// A timed set's control is the same circle with ▶ in it until logged, and ■ while it runs, in the ring's colour
/// (APEX README, "Workout session, timed sets"; the live demo's 11 px play and 10 px stop).
struct SetTick: View {
    enum Look: Equatable {
        /// Can be logged: the grey ring.
        case available
        /// The next set to log: the accent ring and tint.
        case next
        /// A timed set running: the accent ring and tint, with ■.
        case running
        case logged
    }

    let look: Look
    /// A timed set's control: ▶ and ■ in the ring.
    var isTimed = false
    let toggle: () -> Void

    static let diameter: CGFloat = 28
    private static let ringWidth: CGFloat = 1.5
    private static let nextRingWidth: CGFloat = 2
    /// The demo's glyphs: an 11 px play, nudged 1 px right to sit centred by eye, and a 10 px stop.
    private static let playGlyph: CGFloat = 11
    private static let playNudge: CGFloat = 1
    private static let stopGlyph: CGFloat = 10

    private var isTicked: Bool { look == .logged }

    var body: some View {
        let isTicked = isTicked
        return Button(action: toggle) {
            ZStack {
                switch look {
                case .available:
                    Circle().strokeBorder(Tokens.Color.ringPlanned, lineWidth: Self.ringWidth)
                case .next, .running:
                    Circle()
                        .fill(Tokens.Color.accentTint)
                        .strokeBorder(Tokens.Color.accent, lineWidth: Self.nextRingWidth)
                case .logged:
                    Circle().fill(Tokens.Color.moss)
                }
                if isTimed, !isTicked { glyph }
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
            .animation(Tokens.Motion.quick, value: look)
        }
        .buttonStyle(.plain)
        // For the journeys: whether it is ticked, read back after a kill.
        .accessibilityValue(isTicked ? "ticked" : look == .running ? "running" : "")
    }

    /// ▶, or ■ while it runs: grey on a grey ring, the accent on the accent's.
    private var glyph: some View {
        let isRunning = look == .running
        return Image(systemName: isRunning ? "stop.fill" : "play.fill")
            .resizable()
            .scaledToFit()
            .frame(width: isRunning ? Self.stopGlyph : Self.playGlyph)
            .offset(x: isRunning ? 0 : Self.playNudge)
            .foregroundStyle(look == .available ? Tokens.Color.textMuted : Tokens.Color.accent)
            .transition(.opacity.animation(Tokens.Motion.quick))
    }
}
