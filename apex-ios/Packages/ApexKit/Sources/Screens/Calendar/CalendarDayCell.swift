import ScreenModels
import SwiftUI

/// A day of Calendar's month: its date in a circle. Done is the moss circle with its date dark on it, an earlier
/// program's done day a moss ring, today the blue ring, a planned day ahead the hollow ring, one behind with
/// nothing logged the dashed ring, any other the bare date (calendar-decisions, "Day states" and "Previous-program
/// days"). The measurements are the demo's 2f (design/export/app/calendar.dc.html: 50 px rows, 36 px circles,
/// 14 px dates, the 7 px row under the circle that holds the cardio dot). The rings are This week's
/// (`WeekDayCell`); today's fill is the system's 10% tint, as there.
struct CalendarDayCell: View {
    let day: CalendarDay

    private enum Metric {
        static let row: CGFloat = 50
        static let circle: CGFloat = 36
        /// The circle's gap to the dot's row, and that row (`gap:3px`, `height:7px`): kept so the circle sits
        /// where the demo draws it, though no dot is drawn until cardio is logged.
        static let dotGap: CGFloat = 3
        static let dotRow: CGFloat = 7
        static let todayRing: CGFloat = 2
        static let ring: CGFloat = 1.5
        static let notLoggedRing: CGFloat = 1
        static let notLoggedDash: [CGFloat] = [2.5, 2.5]
    }

    var body: some View {
        VStack(spacing: Metric.dotGap) {
            Text(day.number)
                .font(isBold ? Tokens.Typography.cardName : Tokens.Typography.buttonSecondary)
                .foregroundStyle(numberColor)
                .frame(width: Metric.circle, height: Metric.circle)
                .background { circle }
            Color.clear.frame(height: Metric.dotRow)
        }
        .frame(maxWidth: .infinity)
        .frame(height: Metric.row)
    }

    @ViewBuilder private var circle: some View {
        switch day.mark {
        case .done:
            Circle()
                .fill(Tokens.Color.moss)
                .strokeBorder(day.isToday ? Tokens.Color.accent : .clear, lineWidth: Metric.todayRing)
        case .doneEarlier:
            Circle().strokeBorder(Tokens.Color.moss, lineWidth: Metric.ring)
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
        case .none:
            EmptyView()
        }
    }

    private var isBold: Bool { day.mark == .done || day.mark == .today }

    private var numberColor: Color {
        switch day.mark {
        case .done: Tokens.Color.onAccent
        case .doneEarlier: Tokens.Color.moss
        case .today: Tokens.Color.text
        case .planned: Tokens.Color.textSecondary
        case .notLogged, .none: Tokens.Color.textMuted
        }
    }
}
