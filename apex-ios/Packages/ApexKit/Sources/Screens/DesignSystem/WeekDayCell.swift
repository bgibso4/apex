import ScreenModels
import SwiftUI

/// One day of a week's strip: its letter over its date in a circle. Today is ringed in blue, a day ahead that the
/// run plans a session on has a hollow ring, one behind today with nothing logged a dashed ring, any other is the
/// bare date. Home's This week card and the Workout tab's strip draw a day alike. Design: home-decisions, the
/// Locked table ("Week strip", "Day states"); the measurements are the Home demo's and the Workout demo's
/// (design/export/app/home.dc.html, workout.dc.html); today's fill is the system's 10% tint, where the demos draw
/// 14%. The dashed ring is the Home demo's (the 17: one point, in the muted grey of its date); the Workout demo
/// draws its own a little heavier and darker, and one cell draws both.
struct WeekDayCell: View {
    let day: WeekStripDay
    /// Whether the letter is lit: today's on Home, the picked day's on the Workout tab.
    let isLit: Bool
    /// A day just done is drawn as today a moment longer, then ticked as he watches: Done on Workout complete
    /// (motion-decisions w20, A, Locked).
    var isHeld = false

    /// What the circle draws.
    private var mark: WeekStripDay.Mark {
        isHeld && day.mark == .done ? .today : day.mark
    }

    private enum Metric {
        static let letterToCircle: CGFloat = 6
        static let circle: CGFloat = 32
        static let todayRing: CGFloat = 2
        static let plannedRing: CGFloat = 1.5
        static let notLoggedRing: CGFloat = 1
        /// A dash and the gap after it: what the demo's `1px dashed` comes to in its picture.
        static let notLoggedDash: [CGFloat] = [2.5, 2.5]
    }

    var body: some View {
        VStack(spacing: Metric.letterToCircle) {
            Text(day.letter)
                .font(Tokens.Typography.eyebrow)
                .foregroundStyle(isLit ? Tokens.Color.text : Tokens.Color.textMuted)
            Text(day.number)
                .font(Tokens.Typography.value)
                .foregroundStyle(numberColor)
                .frame(width: Metric.circle, height: Metric.circle)
                .background { circle }
                // A day turning done pops as a set's tick does (Ben's `tickPop`: design/README.md, "Decided on the
                // phone"); a day drawn done from the start does not.
                .keyframeAnimator(initialValue: 1, trigger: mark == .done) { cell, scale in
                    cell.scaleEffect(mark == .done ? scale : 1)
                } keyframes: { _ in
                    MoveKeyframe(Tokens.Motion.Scale.tickPopStart)
                    CubicKeyframe(Tokens.Motion.Scale.tickPopPeak, duration: Tokens.Motion.Duration.tickPopRise)
                    CubicKeyframe(1, duration: Tokens.Motion.Duration.tickPopSettle)
                }
                .animation(Tokens.Motion.quick, value: mark)
        }
    }

    @ViewBuilder private var circle: some View {
        switch mark {
        case .today:
            Circle()
                .fill(Tokens.Color.accentTint)
                .strokeBorder(Tokens.Color.accent, lineWidth: Metric.todayRing)
        case .planned:
            Circle()
                .strokeBorder(Tokens.Color.ringPlanned, lineWidth: Metric.plannedRing)
        case .notLogged:
            Circle()
                .strokeBorder(
                    Tokens.Color.textMuted,
                    style: StrokeStyle(lineWidth: Metric.notLoggedRing, dash: Metric.notLoggedDash))
        case .done:
            // The moss circle with its check, its date gone (the Workout demo's "Today done").
            Circle()
                .fill(Tokens.Color.moss)
                .strokeBorder(day.isToday ? Tokens.Color.accent : .clear, lineWidth: Metric.todayRing)
                .overlay {
                    Image(systemName: "checkmark")
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.onAccent)
                }
        case .none:
            EmptyView()
        }
    }

    private var numberColor: Color {
        switch mark {
        case .today: Tokens.Color.text
        // The check takes the date's place.
        case .done: .clear
        case .planned: Tokens.Color.textSecondary
        case .notLogged, .none: Tokens.Color.textMuted
        }
    }
}
