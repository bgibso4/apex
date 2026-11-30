import Core

/// One day of the week as a pill in Change schedule: its letter, picked or not.
public nonisolated struct DayPill: Equatable, Sendable {
    public let weekday: Weekday
    /// "W".
    public let letter: String
    /// "Wednesday": the day in full, which tells Tuesday's pill from Thursday's.
    public let name: String
    public let isChosen: Bool

    init(_ weekday: Weekday, isChosen: Bool) {
        self.weekday = weekday
        letter = weekday.letter
        name = weekday.name
        self.isChosen = isChosen
    }
}
