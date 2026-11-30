import Training

/// One day of Your week in Change schedule: the day, and its session or Rest. Design: APEX README, Program actions
/// ("Your week (each day with its session or Rest)").
public nonisolated struct ScheduleRow: Equatable, Sendable {
    /// "Wed".
    public let day: String
    /// The session's name, or "Rest". Two sessions on one day are one row: the sheet is always seven.
    public let name: String
    public let isRest: Bool

    init(_ day: ScheduledWeekday) {
        self.day = day.weekday.short
        isRest = day.sessions.isEmpty
        name = isRest ? "Rest" : day.sessions.map(\.name).joined(separator: ", ")
    }
}
