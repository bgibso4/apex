import Core
import Foundation
import Training

/// Home's next-day pain check-in, above Today: the card and the words of the sheet it opens. Design: home-decisions
/// turns 21 and 29b (Locked), the Home demo's check-in (design/export/app/home.dc.html): "● Check-in due", "How’s the
/// pain today?", "Tue’s run · 32 min · 3.4 mi", Rate; the sheet's "Check-in · Run 2 days ago" and "Tue, Aug 18 · 32
/// min · 3.4 mi".
public nonisolated struct CheckInCard: Equatable, Identifiable, Sendable {
    public var id: UUID { runID }
    /// The run it asks about: whose Pain after Save writes.
    public let runID: UUID
    public let eyebrow = "Check-in due"
    public let title = "How’s the pain today?"
    /// At the card's right: text, since the whole card is the button.
    public let action = "Rate"
    /// "Tue’s run · 32 min · 3.4 mi".
    public let context: String
    /// "Check-in · Run yesterday", "Run 2 days ago".
    public let sheetEyebrow: String
    /// "Tue, Aug 18 · 32 min · 3.4 mi".
    public let sheetContext: String
    /// Beside the value: "/ 10".
    public let outOf = "/ \(PainCheckIn.scale.upperBound)"
    /// The value until the scale is touched (turn 21b: no default).
    public let unpicked = "–"
    /// Under the scale's ends.
    public let lowEnd = "\(PainCheckIn.scale.lowerBound) · none"
    public let highEnd = "\(PainCheckIn.scale.upperBound) · worst"
    public let save = "Save"
    public let notNow = "Not now"

    /// Of `run`, its distance in the Distance setting's unit (`measures`), on `today`.
    init(_ run: LoggedRun, measures: Measures, today: Day) {
        // Said as Workout complete says a length (`SummaryStat.time`), in whole minutes, rounded down.
        let time = SummaryStat.time(minutes: run.seconds / 60).text
        let distance = measures.distanceWithUnit(run.meters)
        runID = run.id
        context = "\(run.day.weekday.short)’s run · \(time) · \(distance)"
        sheetContext = "\(run.day.weekdayMonthAndDay) · \(time) · \(distance)"
        sheetEyebrow = "Check-in · \(Self.when(today.days(since: run.day)))"
    }

    /// The run's day from today, in calendar days: only ever 1 or 2 (`PainCheckIn.daysAfter`).
    private static func when(_ days: Int) -> String {
        days == 1 ? "Run yesterday" : "Run \(days) days ago"
    }
}
