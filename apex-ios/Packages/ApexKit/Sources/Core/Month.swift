/// A month of the calendar, with no time zone, as a `Day` has none: what Calendar shows one of at a time.
public struct Month: Hashable, Comparable, Sendable {
    /// The month's first day.
    public let first: Day

    /// The month `day` is in.
    public init(containing day: Day) {
        first = day.adding(days: 1 - Self.dayOfMonth(day))
    }

    /// Every day of the month, from its first.
    public var days: [Day] {
        let next = adding(months: 1).first
        return (0..<next.days(since: first)).map { first.adding(days: $0) }
    }

    /// The month `months` after this one, or before it when the count is negative.
    public func adding(months: Int) -> Self {
        let (year, month) = Self.parts(of: first)
        let index = year * 12 + (month - 1) + months
        let (newYear, newMonth) = index.quotientAndRemainder(dividingBy: 12)
        return Self(first: Self.firstDay(year: newYear, month: newMonth + 1))
    }

    /// 1 for January to 12 for December.
    public var number: Int { Self.parts(of: first).1 }

    /// How many months after `other` this month is. Negative when it is earlier.
    public func months(since other: Self) -> Int {
        let (year, month) = Self.parts(of: first)
        let (otherYear, otherMonth) = Self.parts(of: other.first)
        return (year - otherYear) * 12 + month - otherMonth
    }

    public static func < (earlier: Self, later: Self) -> Bool { earlier.first < later.first }

    private init(first: Day) {
        self.first = first
    }

    /// The day of the month, from 1, read from the day's own date (`2026-08-20`).
    private static func dayOfMonth(_ day: Day) -> Int { number(in: day.iso, from: 8, length: 2) }

    private static func parts(of day: Day) -> (year: Int, month: Int) {
        (number(in: day.iso, from: 0, length: 4), number(in: day.iso, from: 5, length: 2))
    }

    private static func number(in iso: String, from offset: Int, length: Int) -> Int {
        let start = iso.index(iso.startIndex, offsetBy: offset)
        // A Day always writes itself as yyyy-mm-dd, so its digits always read as a number.
        return Int(iso[start..<iso.index(start, offsetBy: length)]) ?? 0
    }

    private static func firstDay(year: Int, month: Int) -> Day {
        let iso = "\(year)-\(month < 10 ? "0" : "")\(month)-01"
        // Every month has a first day, so the date always parses.
        guard let day = Day(iso: iso) else { fatalError("No first day for \(iso)") }
        return day
    }
}
