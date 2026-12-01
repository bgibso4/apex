import ScreenModels
import SwiftUI

/// Home's This week card: seven days, each its letter over its date in a circle. Today is ringed in blue, a day
/// the run plans a session on has a hollow ring, any other is the bare date.
/// Design: home-decisions, the Locked table ("Week strip", "Day states") and turn 36b. The measurements are the
/// Home demo's (design/export/app/home.dc.html). A day is drawn by `WeekDayCell`.
/// Home makes it a button: a tap opens History until Calendar (turn 35a; segment 10) exists and takes the tap.
struct ThisWeekCard: View {
    let days: [WeekStripDay]

    private static let label = "This week"

    private enum Metric {
        static let labelToDays: CGFloat = 12
        static let dayGap: CGFloat = 4
        /// The demo pads this card 16 at its foot, more than a card's own padding (`padding:14px 16px 16px`).
        static let padding = EdgeInsets.card(bottom: 16)
    }

    var body: some View {
        Card(padding: Metric.padding) {
            VStack(alignment: .leading, spacing: Metric.labelToDays) {
                Eyebrow(text: Self.label)
                HStack(spacing: Metric.dayGap) {
                    ForEach(days, id: \.day) { day in
                        WeekDayCell(day: day, isLit: day.mark == .today)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }
}
