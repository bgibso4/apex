import Core
import Foundation
import Training

/// A workout's row: the glance (history-decisions, "Rows": the session's name, then its sets and PRs in moss, the
/// date on the right), the Moved tag, and the time under the date on a day with two (9b).
public nonisolated struct HistoryRow: Identifiable, Equatable, Sendable {
    /// When it started, and its session: no two workouts share both.
    public let id: String
    /// The workout's stored id: what a tap opens (Session detail).
    public let workoutID: UUID?
    public let title: String
    /// "17 of 17 sets".
    public let sets: String
    /// "1 PR", "2 PRs". Nil with none.
    public let records: String?
    public let isMoved: Bool
    /// "Tue, Sep 22".
    public let date: String
    /// "6:40 PM", where he was (`timeOfDayAsWritten`). Only on a day with two workouts.
    public let time: String?

    init(_ entry: HistoryEntry, showsTime: Bool) {
        id = "\(entry.record.startedAt.timeIntervalSince1970) \(entry.session.id)"
        workoutID = entry.record.id
        title = entry.session.name
        sets = entry.summary.setsLine
        records = entry.summary.recordsLine
        isMoved = entry.isMoved
        date = entry.day.weekdayMonthAndDay
        time = showsTime ? entry.record.timeOfDayAsWritten : nil
    }
}
