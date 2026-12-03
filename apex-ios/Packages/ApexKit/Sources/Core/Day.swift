import Foundation

/// A day on the calendar, with no time and no time zone: what a schedule is written in.
/// An instant read in another time zone lands on another day; a `Day` does not move.
public struct Day: Hashable, Comparable, Sendable {
    /// The day's own midnight in GMT, where no clock change shortens or stretches a day.
    private let midnight: Date

    private static let gmt: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    private static let isoStyle = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day()

    /// The day it is at `date` for someone in `timeZone`.
    public init(_ date: Date, in timeZone: TimeZone) {
        var local = Self.gmt
        local.timeZone = timeZone
        // The local day's start, moved by the zone's offset, is that same day in GMT. Where a zone's clocks skip
        // midnight the start is not 00:00, so the result is brought back to the GMT day's own midnight.
        let start = local.startOfDay(for: date)
        midnight = Self.gmt.startOfDay(for: start.addingTimeInterval(TimeInterval(timeZone.secondsFromGMT(for: start))))
    }

    /// A day written as `2026-08-03`. Nil for anything else, and for a day no calendar has (`2026-02-30`).
    public init?(iso: String) {
        // try? because a text that does not parse is simply not a day. The comparison rejects what the parser
        // reads more loosely than it writes.
        guard let date = try? Date(iso, strategy: Self.isoStyle), date.formatted(Self.isoStyle) == iso else {
            return nil
        }
        midnight = date
    }

    private init(midnight: Date) {
        self.midnight = midnight
    }

    public var iso: String { midnight.formatted(Self.isoStyle) }

    /// The day's start in `timeZone`: the instant a system date picker reading that zone shows as this day, and that
    /// `Day(_:in:)` turns back into it. Where a zone's clocks skip midnight, the day's first moment.
    public func midnight(in timeZone: TimeZone) -> Date {
        var there = Calendar(identifier: .gregorian)
        there.timeZone = timeZone
        let parts = Self.gmt.dateComponents([.year, .month, .day], from: midnight)
        return there.date(from: parts).map(there.startOfDay) ?? midnight
    }

    /// How many days after `other` this day is. Negative when it is earlier.
    public func days(since other: Self) -> Int {
        // Both are GMT midnights, so the calendar always has a whole number of days to give.
        Self.gmt.dateComponents([.day], from: other.midnight, to: midnight).day ?? 0
    }

    /// The day `days` after this one, or before it when the count is negative.
    public func adding(days: Int) -> Self {
        // A GMT midnight a whole number of days from another is a GMT midnight, and the calendar can always count it.
        Self(midnight: Self.gmt.date(byAdding: .day, value: days, to: midnight) ?? midnight)
    }

    public var weekday: Weekday {
        // The calendar counts a week's days from Sunday, 1 to 7.
        Weekday.sunday.week[Self.gmt.component(.weekday, from: midnight) - 1]
    }

    /// The day as `style` writes it, read on the day's own calendar whatever zone the style came with: a day has
    /// none. "Aug 3" for a style of the month and the day.
    public func formatted(_ style: Date.FormatStyle) -> String {
        var style = style
        style.calendar = Self.gmt
        style.timeZone = .gmt
        return midnight.formatted(style)
    }

    public static func < (earlier: Self, later: Self) -> Bool { earlier.midnight < later.midnight }
}
