/// A row of Calendar's month, top to bottom: a week, or the line above the week a program or a block starts in
/// (calendar-decisions, the Locked table: "Boundary placement", "Boundary labels").
public nonisolated enum CalendarRow: Equatable, Sendable {
    /// "Pillars · Hypertrophy · Aug 3": the main line, bold over a solid rule.
    case program(String)
    /// "Strength · Week 6": dimmer, over a dotted rule.
    case block(String)
    /// Seven places from the day the week opens on; nil where the day is not of the month.
    case week([CalendarDay?])

    public var isWeek: Bool {
        if case .week = self { true } else { false }
    }
}
