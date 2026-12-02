import SwiftUI

/// The circle a day of the calendar is drawn in, wherever days are drawn: This week, the Workout tab's strip and
/// Calendar (home-decisions, "Day states"; calendar-decisions, "Day states" and "Previous-program days"). Its view
/// sets the size. The dashed ring is the Home demo's (one point, in the muted grey of its date).
enum DayRing {
    case today
    case planned
    case notLogged
    /// The moss circle, ringed in blue when it is today's.
    case done(isToday: Bool)
    /// An earlier program's done day: the moss ring.
    case doneEarlier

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
        case .done(let isToday):
            Circle()
                .fill(Tokens.Color.moss)
                .strokeBorder(isToday ? Tokens.Color.accent : .clear, lineWidth: Metric.todayRing)
        case .doneEarlier:
            Circle().strokeBorder(Tokens.Color.moss, lineWidth: Metric.ring)
        }
    }
}
