import Foundation
import Training

/// Home's Today once the day's training is done: the workout of the run finished today, as an earned card whose
/// whole face opens its Session detail. Design: Home Explorations 13c (Locked, "lighter stats"): "✓ Session
/// complete", the session's name, the day, Time · Sets · PR. Its numbers are Workout complete's (`WorkoutSummary`),
/// so one workout never reads two ways (segment 7's plan, rule taken 6).
public nonisolated struct EveningCard: Equatable, Sendable {
    /// The workout's stored id: what the card opens.
    public let workoutID: UUID
    public let eyebrow = "✓ Session complete"
    /// The session's name.
    public let title: String
    /// "Thursday, Aug 20".
    public let date: String
    /// Time · Sets · PR: sets logged, and "PR" for one PR, "PRs" otherwise.
    public let stats: [SummaryStat]

    /// Of `entry`. Nil for a workout never read from storage, which has no id to open.
    init?(_ entry: HistoryEntry) {
        guard let id = entry.record.id else { return nil }
        let summary = entry.summary
        let records = summary.records.count
        workoutID = id
        title = entry.session.name
        date = entry.day.weekdayNameMonthAndDay
        stats = [
            SummaryStat.time(minutes: summary.minutes),
            SummaryStat([.number("\(summary.setsLogged)")], label: "Sets"),
            SummaryStat([.number("\(records)")], label: records == 1 ? "PR" : "PRs"),
        ]
    }
}
