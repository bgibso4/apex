import Core
import Foundation
import Training

/// A workout's row: the glance (history-decisions, "Rows": the session's name, then its sets and PRs in moss, the
/// date on the right), the Moved tag, and the time under the date on a day with two (9b).
public nonisolated struct HistoryRow: Identifiable, Equatable, Sendable {
    /// When it started, and its session: no two workouts share both.
    public struct Key: Hashable, Sendable {
        let startedAt: Date
        let sessionID: String
    }

    public let id: Key
    public let title: String
    /// "17 of 17 sets".
    public let sets: String
    /// "1 PR", "2 PRs". Nil with none.
    public let records: String?
    public let isMoved: Bool
    /// "Tue, Sep 22".
    public let date: String
    /// "6:40 PM", where he was. Only on a day with two workouts.
    public let time: String?

    init(_ entry: HistoryEntry, showsTime: Bool) {
        let summary = entry.summary
        let records = summary.records.count
        id = Key(startedAt: entry.record.startedAt, sessionID: entry.session.id)
        title = entry.session.name
        sets = "\(summary.setsLogged) of \(summary.setsPlanned) sets"
        self.records = records == 0 ? nil : records == 1 ? "1 PR" : "\(records) PRs"
        isMoved = entry.isMoved
        date = entry.day.weekdayMonthAndDay
        time = showsTime ? entry.record.timeOfDay : nil
    }
}
