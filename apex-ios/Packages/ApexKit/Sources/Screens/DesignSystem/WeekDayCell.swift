import ScreenModels
import SwiftUI

/// One day of a week's strip: its letter over its date in a circle. Today is ringed in blue, a day the run plans
/// a session on has a hollow ring, any other is the bare date. Home's This week card and the Workout tab's strip
/// draw a day alike. Design: home-decisions, the Locked table ("Week strip", "Day states"); the measurements are
/// the Home demo's and the Workout demo's (design/export/app/home.dc.html, workout.dc.html); today's fill is the
/// system's 10% tint, where the demos draw 14%.
struct WeekDayCell: View {
    let day: WeekStripDay
    /// Whether the letter is lit: today's on Home, the picked day's on the Workout tab.
    let isLit: Bool

    private enum Metric {
        static let letterToCircle: CGFloat = 6
        static let circle: CGFloat = 32
        static let todayRing: CGFloat = 2
        static let plannedRing: CGFloat = 1.5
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
        }
    }

    @ViewBuilder private var circle: some View {
        switch day.mark {
        case .today:
            Circle()
                .fill(Tokens.Color.accentTint)
                .strokeBorder(Tokens.Color.accent, lineWidth: Metric.todayRing)
        case .planned:
            Circle()
                .strokeBorder(Tokens.Color.ringPlanned, lineWidth: Metric.plannedRing)
        case .none:
            EmptyView()
        }
    }

    private var numberColor: Color {
        switch day.mark {
        case .today: Tokens.Color.text
        case .planned: Tokens.Color.textSecondary
        case .none: Tokens.Color.textMuted
        }
    }
}
