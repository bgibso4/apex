import ScreenModels
import SwiftUI

/// A day of Calendar's month: its date in a circle. Done is the moss circle with its date dark on it, an earlier
/// program's done day a moss ring, today the blue ring, a planned day ahead the hollow ring, one behind with
/// nothing logged the dashed ring, any other the bare date (calendar-decisions, "Day states" and "Previous-program
/// days"). The measurements are the demo's 2f (design/export/app/calendar.dc.html: 50 px rows, 36 px circles,
/// 14 px dates, the 7 px row under the circle that holds the cardio dot). The circles are `DayRing`'s, as This
/// week's. The day picked wears a bright ring outside its circle, a gap of the card between
/// (`box-shadow:0 0 0 2px #111317, 0 0 0 3.5px #EDEEF0`).
struct CalendarDayCell: View {
    let day: CalendarDay
    let isSelected: Bool

    private enum Metric {
        static let row: CGFloat = 50
        static let circle: CGFloat = 36
        /// The circle's gap to the dot's row, and that row (`gap:3px`, `height:7px`): kept so the circle sits
        /// where the demo draws it, though no dot is drawn until cardio is logged.
        static let dotGap: CGFloat = 3
        static let dotRow: CGFloat = 7
        /// The picked day's ring: 1.5 pt wide, 2 pt outside the circle.
        static let selectionGap: CGFloat = 2
        static let selectionWidth: CGFloat = 1.5
    }

    var body: some View {
        VStack(spacing: Metric.dotGap) {
            Text(day.number)
                .font(isBold ? Tokens.Typography.cardName : Tokens.Typography.buttonSecondary)
                .foregroundStyle(numberColor)
                .frame(width: Metric.circle, height: Metric.circle)
                .background { circle }
                .overlay {
                    if isSelected {
                        Circle()
                            .strokeBorder(Tokens.Color.text, lineWidth: Metric.selectionWidth)
                            .padding(-(Metric.selectionGap + Metric.selectionWidth))
                    }
                }
            Color.clear.frame(height: Metric.dotRow)
        }
        .frame(maxWidth: .infinity)
        .frame(height: Metric.row)
    }

    @ViewBuilder private var circle: some View {
        switch day.mark {
        case .done: DayRing.done(isToday: day.isToday).circle
        case .doneEarlier: DayRing.doneEarlier.circle
        case .today: DayRing.today.circle
        case .planned: DayRing.planned.circle
        case .notLogged: DayRing.notLogged.circle
        case .none: EmptyView()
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
