import SwiftUI

/// The circle a day of the calendar is drawn in, wherever days are drawn: This week, the Workout tab's strip and
/// Calendar (home-decisions, "Day states"; calendar-decisions, "Day states"). Its view
/// sets the size. The dashed ring is the Home demo's (one point, in the muted grey of its date).
enum DayRing {
    case today
    case planned
    case notLogged
    /// The moss circle, today's as any other's: once done, today is not told apart (Ben, 2026-12-04, after four
    /// rounds of the day circle: "maybe we're just overthinking it and it should just be the same as the others";
    /// docs/decisions/2026-12-04-day-circle/).
    case done

    private enum Metric {
        static let todayRing: CGFloat = 2
        static let ring: CGFloat = 1.5
        static let notLoggedRing: CGFloat = 1
        /// A dash and the gap after it: what the demo's `1px dashed` comes to in its picture.
        static let notLoggedDash: [CGFloat] = [2.5, 2.5]
    }

    @ViewBuilder var circle: some View {
        switch self {
        case .today:
            Circle()
                .fill(Tokens.Color.accentTint)
                .strokeBorder(Tokens.Color.accent, lineWidth: Metric.todayRing)
        case .planned:
            Circle().strokeBorder(Tokens.Color.ringPlanned, lineWidth: Metric.ring)
        case .notLogged:
            Circle()
                .strokeBorder(
                    Tokens.Color.textMuted,
                    style: StrokeStyle(lineWidth: Metric.notLoggedRing, dash: Metric.notLoggedDash))
        case .done:
            Circle().fill(Tokens.Color.moss)
        }
    }
}
