import ScreenModels
import SwiftUI

/// Home's This week card: seven days, each its letter over its date in a circle. Today is ringed in blue, a day
/// the run plans a session on has a hollow ring, any other is the bare date.
/// Design: home-decisions, the Locked table ("Week strip", "Day states") and turn 36b. The measurements are the
/// Home demo's (design/export/app/home.dc.html). A day is drawn by `WeekDayCell`.
/// It opens nothing yet: a tap opens Calendar (turn 35a), which is a later segment's.
struct ThisWeekCard: View {
    let days: [WeekStripDay]

    private static let label = "This week"

    private enum Metric {
        static let labelToDays: CGFloat = 12
        static let dayGap: CGFloat = 4
        /// The demo pads this card 16 at its foot, more than a card's own padding.
        static let belowDays: CGFloat = 16 - Tokens.Spacing.cardPaddingVertical
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Metric.labelToDays) {
                Eyebrow(text: Self.label)
                HStack(spacing: Metric.dayGap) {
                    ForEach(days, id: \.day) { day in
                        WeekDayCell(day: day, isLit: day.mark == .today)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.bottom, Metric.belowDays)
        }
    }
}
