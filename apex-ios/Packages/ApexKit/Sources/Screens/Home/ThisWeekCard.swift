import ScreenModels
import SwiftUI

/// Home's This week card: seven days, each its letter over its date in a circle. Today is ringed in blue, a day
/// the run plans a session on has a hollow ring, any other is the bare date.
/// Design: home-decisions, the Locked table ("Week strip", "Day states") and turn 36b. The measurements are the
/// Home demo's (design/export/app/home.dc.html); today's fill is the system's 10% tint, where the demo draws 14%.
/// It opens nothing yet: a tap opens Calendar (turn 35a), which is a later segment's.
struct ThisWeekCard: View {
    let days: [WeekStripDay]

    private static let label = "This week"

    private enum Metric {
        static let labelToDays: CGFloat = 12
        static let dayGap: CGFloat = 4
        static let letterToCircle: CGFloat = 6
        static let circle: CGFloat = 32
        static let todayRing: CGFloat = 2
        static let plannedRing: CGFloat = 1.5
        /// The demo pads this card 16 at its foot, more than a card's own padding.
        static let belowDays: CGFloat = 16 - Tokens.Spacing.cardPaddingVertical
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Metric.labelToDays) {
                Eyebrow(text: Self.label)
                HStack(spacing: Metric.dayGap) {
                    ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                        VStack(spacing: Metric.letterToCircle) {
                            Text(day.letter)
                                .font(Tokens.Typography.eyebrow)
                                .foregroundStyle(day.mark == .today ? Tokens.Color.text : Tokens.Color.textMuted)
                            Text(day.number)
                                .font(Tokens.Typography.value)
                                .foregroundStyle(numberColor(of: day.mark))
                                .frame(width: Metric.circle, height: Metric.circle)
                                .background { circle(of: day.mark) }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.bottom, Metric.belowDays)
        }
    }

    @ViewBuilder
    private func circle(of mark: WeekStripDay.Mark) -> some View {
        switch mark {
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

    private func numberColor(of mark: WeekStripDay.Mark) -> Color {
        switch mark {
        case .today: Tokens.Color.text
        case .planned: Tokens.Color.textSecondary
        case .none: Tokens.Color.textMuted
        }
    }
}
