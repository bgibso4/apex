import Core
import Foundation
import Training

/// Home's next-day pain check-in, above Today: the card and the words of the sheet it opens. Design: home-decisions
/// turns 21 and 29b (Locked), the Home demo's check-in (design/export/app/home.dc.html): "● Check-in due", "How’s the
/// pain today?", "Tue’s run · 32 min · 5.4 km", Rate; the sheet's "Check-in · Run 2 days ago" and "Tue, Aug 18 · 32
/// min · 5.4 km". The app logs no runs, so it asks about the latest finished workout and names its session (NEEDS
/// BEN, issue 208).
public nonisolated struct CheckInCard: Equatable, Identifiable, Sendable {
    public var id: UUID { workoutID }
    /// The workout it asks about: what Save rates.
    public let workoutID: UUID
    public let eyebrow = "Check-in due"
    public let title = "How’s the pain today?"
    /// At the card's right: text, since the whole card is the button.
    public let action = "Rate"
    /// "Tue’s Upper Strength · Heavy Push · 32 min".
    public let context: String
    /// "Check-in · Workout yesterday", "Workout 2 days ago", "Workout today".
    public let sheetEyebrow: String
    /// "Tue, Aug 18 · Upper Strength · Heavy Push · 32 min".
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

    /// Of `workout`, a session of that name, on `today`. Nil for a workout never read from storage, or one in
    /// progress, which has nothing to ask.
    init?(_ workout: WorkoutRecord, session: String, today: Day) {
        guard let id = workout.id, let minutes = workout.minutes else { return nil }
        let day = workout.day
        // Said as Workout complete says a length (`SummaryStat.time`): one spelling everywhere.
        let time = SummaryStat.time(minutes: minutes).text
        workoutID = id
        context = "\(day.weekday.short)’s \(session) · \(time)"
        sheetContext = "\(day.weekdayMonthAndDay) · \(session) · \(time)"
        sheetEyebrow = "Check-in · \(Self.when(today.days(since: day)))"
    }

    /// The workout's day from today, in calendar days.
    private static func when(_ days: Int) -> String {
        switch days {
        case ...0: "Workout today"
        case 1: "Workout yesterday"
        default: "Workout \(days) days ago"
        }
    }
}
