import Foundation

/// The app's clock: the real one, or under `-Today` (UI tests only) the real one moved by whole days, so that the
/// day it is is the day asked for while the time of day, and time passing, stay real. A journey then runs on the
/// same day whatever day it runs on (AGENTS.md, "Where tests go"; on a Saturday Ben's programs rest).
public struct LaunchClock: Sendable {
    /// How many days the real clock is moved: zero with no day asked for.
    private let days: Int
    private let calendar: Calendar

    /// Moved so that `now` falls on `today` in `zone`. Nil leaves the real clock.
    public init(today: Day?, now: Date = .now, in zone: TimeZone = .autoupdatingCurrent) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        self.calendar = calendar
        days = today.map { $0.days(since: Day(now, in: zone)) } ?? 0
    }

    /// The moment it is on this clock when the real one says `real`: the same wall-clock time, `days` days away.
    public func now(at real: Date = .now) -> Date {
        guard days != 0 else { return real }
        return calendar.date(byAdding: .day, value: days, to: real) ?? real
    }
}
