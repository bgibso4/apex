import Core
import ScreenModels
import SwiftUI

/// The Workout tab's week strip, across the top of its day card: this week's seven days, each one a tap that shows
/// it, rest days included. A small bar marks the day shown and slides to the one picked, over
/// `motion.animation.day-marker` (design/README.md, "Decided on the phone"). The bar sits under the run dot's row,
/// 3 pt below it (Ben, 2026-12-04: the day circle's round 2; `draw.py`'s `margin-top:-3px` in a 6 pt gap).
/// Design: workout-decisions turn 3 (3c: "the week strip sits across the top of the day card above a hairline;
/// tap a day to show that day's session below"). The measurements are the Workout demo's
/// (design/export/app/workout.dc.html).
struct WeekStrip: View {
    let days: [WeekStripDay]
    /// The day shown.
    let picked: Day
    /// Today is drawn as not done yet, until Done's tick (w20), and pops as it turns done.
    var holdsToday = false
    var popsToday = false
    let pick: (Day) -> Void

    @Namespace private var marker

    private enum Metric {
        static let dayGap: CGFloat = 4
        static let dotRowToMarker: CGFloat = 3
        static let markerWidth: CGFloat = 16
        static let markerHeight: CGFloat = 3
        static let markerCorner: CGFloat = 2
    }

    private static let markerID = "marker"

    var body: some View {
        HStack(spacing: Metric.dayGap) {
            ForEach(Array(days.enumerated()), id: \.element.day) { index, day in
                Button {
                    pick(day.day)
                } label: {
                    VStack(spacing: Metric.dotRowToMarker) {
                        WeekDayCell(
                            day: day,
                            isLit: day.day == picked,
                            isHeld: holdsToday && day.isToday,
                            popsIn: popsToday && day.isToday
                        )
                        // Every day keeps the marker's room, so the strip is one height whichever is picked.
                        ZStack {
                            if day.day == picked {
                                RoundedRectangle(cornerRadius: Metric.markerCorner)
                                    .fill(Tokens.Color.text)
                                    .matchedGeometryEffect(id: Self.markerID, in: marker)
                            }
                        }
                        .frame(width: Metric.markerWidth, height: Metric.markerHeight)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                // For the journey: a day is found by its place in the week, whatever the date.
                .accessibilityIdentifier("workout.strip.\(index)")
            }
        }
        // Quicker than the day's content sliding in (Ben, 2026-11-30: "it needs to be a little faster"). The
        // marker and the picked day's lit letter change together, on this one timing.
        .animation(Tokens.Motion.dayMarker, value: picked)
    }
}
