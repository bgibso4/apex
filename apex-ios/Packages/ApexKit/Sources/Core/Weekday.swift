/// A day of the week. In the design's order: a week is drawn Monday to Sunday, so that is how the cases sort.
public enum Weekday: Int, CaseIterable, Comparable, Sendable {
    case monday = 1
    case tuesday, wednesday, thursday, friday, saturday, sunday

    public static func < (earlier: Self, later: Self) -> Bool { earlier.rawValue < later.rawValue }
}
