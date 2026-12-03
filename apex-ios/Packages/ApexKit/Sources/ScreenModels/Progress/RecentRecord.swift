import Core
import Foundation
import Training

/// A row of Recent PRs: "Back Squat", "8-rep record · Mon", "285 lb" (progress-decisions, Locked "Recent PRs").
public nonisolated struct RecentRecord: Equatable, Sendable, Identifiable {
    public let id: Int
    public let name: String
    /// What it is and the day it was set.
    public let line: String
    public let value: String
    /// The workout that set it, which the row opens (Session detail). Nil only for a workout never read from storage.
    public let workout: UUID?

    /// Every PR of `entries` as History judged it (`WorkoutSummary.records`), the newest workout first, a
    /// workout's in its session's order.
    static func records(of entries: [HistoryEntry], today: Day) -> [Self] {
        let records = entries.flatMap { entry in entry.summary.records.map { (entry, $0) } }
        return records.enumerated().map { index, pair in
            let (entry, record) = pair
            let kind: String =
                switch record.kind {
                case .estimatedMax: "Est. 1RM"
                case .reps(let count, _): "\(count)-rep record"
                }
            return Self(
                id: index,
                name: record.exercise.name,
                line: "\(kind) · \(written(entry.day, today: today))",
                // Every screen's weights but Session detail's follow the setting in follow-up 7.
                value: record.kind.value(in: .standard),
                workout: entry.record.id
            )
        }
    }

    /// "Today", the weekday within the six days before today ("Mon"), else the date ("Oct 15"): the demo's rows.
    private static func written(_ day: Day, today: Day) -> String {
        switch today.days(since: day) {
        case 0: "Today"
        case 1...6: day.weekday.short
        default: day.monthAndDay
        }
    }
}
