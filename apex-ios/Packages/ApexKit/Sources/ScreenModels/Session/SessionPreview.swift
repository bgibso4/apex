import Core
import Training

/// A session's preview, the page a session's row in a program's Weeks opens: when it is, what it is, and the
/// session laid out. Read only: nothing starts from it. Design: calendar-decisions turn 8a ("back, the date as
/// the title, the day's card, then warm-up, exercises and post-workout, as the Workout tab lists them; no
/// Start"); overview-decisions turn 6 ("a session previews").
public nonisolated struct SessionPreview: Hashable, Sendable {
    /// The page's title: the session's day, "Fri, Aug 21". "Week 4" for a session with no day: one of a program
    /// that is not running, and one a pause leaves undated.
    public let title: String
    public let card: SessionCard
    /// The session laid out, or the failure of the read of the est. 1RMs its main lifts' weights come from: the
    /// page says the failure where the lists would be, never rows that have lost their weights.
    public let plan: Loaded<SessionPlan>

    /// `session` in week `number` of `program`. `day` is the day a run puts it on, and `today` the day it is.
    /// `maxes` are the est. 1RMs in pounds by exercise, or the failure of their read.
    package init(
        of session: Program.Session,
        inWeek number: Int,
        of program: Program,
        day: Day?,
        today: Day?,
        maxes: Loaded<[Exercise.ID: Double]>
    ) {
        let week = "Week \(number)"
        let block = program.blockName(ofWeek: number)
        let eyebrow: String =
            if let day, day == today {
                "Today · \(day.weekdayMonthAndDay)"
            } else {
                [day?.weekdayMonthAndDay, week, block].compactMap(\.self).joined(separator: " · ")
            }
        plan = maxes.map { SessionPlan(of: [session], inWeek: number, of: program, maxes: $0) }
        title = day?.weekdayMonthAndDay ?? week
        card = SessionCard(eyebrow: eyebrow, title: session.name, line: SessionPlan.count(of: [session]))
    }
}
