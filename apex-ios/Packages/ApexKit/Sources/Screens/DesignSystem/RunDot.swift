import SwiftUI

/// The row under a day's circle that holds its run dot, in every view of days: This week, the Workout tab's strip
/// and Calendar (Ben, 2026-12-04: the day circle's round 2, "the run dot under the circle in all three views";
/// docs/decisions/2026-12-04-day-circle/). The measurements are the Calendar demo's 2f
/// (design/export/app/calendar.dc.html: `gap:3px` under the circle, a `height:7px` row, a
/// `width:4px;height:4px;border-radius:999px` dot in `#8F9098`). Every day keeps the row, so a week is one height
/// whichever days have a run.
struct RunDot: View {
    /// A run was logged that day.
    let isShown: Bool

    enum Metric {
        /// The circle's gap to the row.
        static let gap: CGFloat = 3
        static let row: CGFloat = 7
        static let dot: CGFloat = 4
    }

    var body: some View {
        Color.clear
            .frame(height: Metric.row)
            .overlay {
                if isShown {
                    Capsule()
                        .fill(Tokens.Color.textSecondary)
                        .frame(width: Metric.dot, height: Metric.dot)
                }
            }
    }
}
