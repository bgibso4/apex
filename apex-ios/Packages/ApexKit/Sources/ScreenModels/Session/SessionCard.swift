import Core
import Training

/// What stands above a session laid out: when it is, its name, and how many exercises it has. The top of the
/// Workout tab's day card and the card of a session's preview. Design: workout-decisions turn 3 (3c) and
/// calendar-decisions turn 8a ("the day's card"). No session's length is shown: no program states one, and an
/// estimate on the Today cards is open (Ben, 2026-11-30; the roadmap, "Waiting on design").
public nonisolated struct SessionCard: Hashable, Sendable {
    /// "Today · Thursday, Aug 20" on the Workout tab; "Fri, Aug 21 · Week 3 · Hypertrophy" on a preview.
    public let eyebrow: String
    /// The session's name. Two planned on one day share the card, joined by a comma.
    public let title: String
    /// "6 exercises". Nil for a session that lists none.
    public let line: String?

    /// How a day's sessions are named in one line: the session's name, or the names of the sessions that share
    /// the day, joined by a comma. A day's card, a rest day's footnote and a row of Change schedule's week all
    /// say it this way.
    static func title(of sessions: [Program.Session]) -> String {
        sessions.map(\.name).joined(separator: ", ")
    }

    /// How a day's card is headed: "Today · Thu, Aug 20" on the day, else the day and then `after`, "Fri, Aug 21 ·
    /// Week 3 · Hypertrophy" (a preview, a day of Calendar), each part left out when it is nil. A session's preview
    /// and Calendar's day card both say it this way.
    static func eyebrow(on day: Day?, today: Day?, after: [String?]) -> String {
        if let day, day == today { return "Today · \(day.weekdayMonthAndDay)" }
        return ([day?.weekdayMonthAndDay] + after).compactMap(\.self).joined(separator: " · ")
    }

    package init(eyebrow: String, title: String, line: String?) {
        self.eyebrow = eyebrow
        self.title = title
        self.line = line
    }
}
