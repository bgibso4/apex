import Core

/// Home's Today card on a day the run plans nothing: the day, that it is a rest day, and what comes next as a
/// footnote. No button. Design: home-decisions turns 13b and 32b (Home Explorations: the Home demo has no rest day).
public nonisolated struct RestDayCard: Equatable, Sendable {
    /// The next session, under the card's hairline.
    public struct Next: Equatable, Sendable {
        /// "Tomorrow", or the day when it is later than that: "Sat, Aug 22".
        public let label: String
        /// The session's name. Two on one day are joined by a comma.
        public let name: String

        package init(label: String, name: String) {
            self.label = label
            self.name = name
        }
    }

    /// "Wednesday, Aug 19".
    public let eyebrow: String
    public let title = "Rest day"
    /// "Nothing planned today" on Home; "Nothing planned" on the Workout tab, where the day may be another.
    public let line: String
    /// Nil when the run has no session left with a day.
    public let next: Next?

    package init(eyebrow: String, line: String = "Nothing planned today", next: Next?) {
        self.eyebrow = eyebrow
        self.line = line
        self.next = next
    }

    /// Home's rest day `today` is, in a run that plans `planned`: its sessions by the day each is on.
    init(on today: Day, planned: [Day: [RunSession]]) {
        self.init(eyebrow: today.weekdayNameMonthAndDay, next: Next(after: today, planned: planned))
    }
}

nonisolated extension RestDayCard.Next {
    /// The first session the run dates after `today`: "Tomorrow", or its day when it is later than that. Nil when
    /// none is left.
    init?(after today: Day, planned: [Day: [RunSession]]) {
        guard let day = planned.keys.filter({ $0 > today }).min() else { return nil }
        self.init(
            label: day == today.adding(days: 1) ? "Tomorrow" : day.weekdayMonthAndDay,
            name: planned[day, default: []].map(\.session.name).joined(separator: ", ")
        )
    }
}
