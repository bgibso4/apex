import Core

/// A time Ben chose the day his week opens on, for one run: the day of the week, and the day he chose it. What he
/// did, never what follows from it: which weeks then open on that day is worked out from the two (`ProgramRun`).
public struct ProgramWeekStart: Equatable, Sendable {
    public let weekday: Weekday
    public let chosenOn: Day

    public init(weekday: Weekday, chosenOn: Day) {
        self.weekday = weekday
        self.chosenOn = chosenOn
    }
}
