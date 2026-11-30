/// A day of the week. A week has no first day of its own: the program says which day its week opens on, and a
/// screen lists the days from there (`week`).
public enum Weekday: CaseIterable, Sendable {
    case monday, tuesday, wednesday, thursday, friday, saturday, sunday

    /// The seven days of a week that opens on this day, in order.
    public var week: [Self] {
        let days = Self.allCases
        guard let first = days.firstIndex(of: self) else { return days }
        return Array(days[first...] + days[..<first])
    }

    /// How many days from this day of the week until `other` next comes round: none when it is the same day, six
    /// at most.
    public func days(until other: Self) -> Int {
        week.firstIndex(of: other) ?? 0
    }
}
