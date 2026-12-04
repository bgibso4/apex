import Core
import Foundation
import Training

/// A row of History: a workout's glance (history-decisions, "Rows": the session's name, then its sets and PRs in
/// moss, the date on the right), the Moved tag, the time under the date on a day with two (9b), and the runs folded
/// into it as a third line; or a run on a day with no workout ("Run", "4.2 mi · 41 min", the date).
public nonisolated struct HistoryRow: Identifiable, Equatable, Sendable {
    /// When it started, and its session (no two workouts share both); a run row's own id.
    public let id: String
    /// The workout's stored id: what a tap opens (Session detail). Nil for a run row.
    public let workoutID: UUID?
    /// A run row's run: what its tap opens (the Run tab's detail sheet). Nil for a workout's row.
    public let runID: UUID?
    public let title: String
    /// "17 of 17 sets"; a run row's "4.2 mi · 41 min".
    public let sets: String
    /// "1 PR", "2 PRs". Nil with none.
    public let records: String?
    public let isMoved: Bool
    /// "Tue, Sep 22".
    public let date: String
    /// "6:40 PM", where he was (`timeOfDayAsWritten`). Only on a day with two workouts.
    public let time: String?
    /// The runs folded into a workout's row, one line each (NEEDS BEN 3: the demo draws only the first).
    public let cardio: [CardioLine]

    init(_ item: HistoryItem, showsTime: Bool, measures: Measures) {
        switch item {
        case .workout(let entry, let runs):
            id = "\(entry.record.startedAt.timeIntervalSince1970) \(entry.session.id)"
            workoutID = entry.record.id
            runID = nil
            title = entry.session.name
            sets = entry.summary.setsLine
            records = entry.summary.recordsLine
            isMoved = entry.isMoved
            time = showsTime ? entry.record.timeOfDayAsWritten : nil
            cardio = runs.map { CardioLine($0, measures: measures) }
        case .run(let run, _):
            let line = CardioLine(run, measures: measures)
            id = "run \(run.id)"
            workoutID = nil
            runID = run.id
            title = line.kind
            sets = line.detail
            records = nil
            isMoved = false
            time = nil
            cardio = []
        }
        date = item.day.weekdayMonthAndDay
    }
}
