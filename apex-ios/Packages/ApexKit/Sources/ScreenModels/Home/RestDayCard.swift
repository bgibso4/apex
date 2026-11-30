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
    public let line = "Nothing planned today"
    /// Nil when the run has no session left with a day.
    public let next: Next?

    package init(eyebrow: String, next: Next?) {
        self.eyebrow = eyebrow
        self.next = next
    }

    /// The rest day `today` is, in a run that plans `planned`: its sessions' names by the day each is on.
    init(on today: Day, planned: [Day: [String]]) {
        let next = planned.keys.filter { $0 > today }.min().map { day in
            Next(
                label: day == today.adding(days: 1) ? "Tomorrow" : day.weekdayMonthAndDay,
                name: (planned[day] ?? []).joined(separator: ", ")
            )
        }
        self.init(eyebrow: today.weekdayNameMonthAndDay, next: next)
    }
}
