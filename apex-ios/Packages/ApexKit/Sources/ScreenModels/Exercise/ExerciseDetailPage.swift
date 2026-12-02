import Core
import Training

/// Exercise detail on one period of one chip (exercise-detail-notes; plan 2026-12-02-exercise-detail, "Data"): the
/// card's numbers for the period; the rep records and the sessions, which are the exercise's whole history.
public nonisolated struct ExerciseDetailPage: Equatable, Sendable {
    /// The dates between the arrows, or on Program the program's name.
    public let label: String
    public let canGoBack: Bool
    public let canGoForward: Bool
    /// "368": the mean of the best three sessions' est. 1RMs in the period. Nil with none there.
    public let now: String?
    /// "370 · Oct 15": the best session's est. 1RM on or before the period's last day, and its day (rule 4).
    public let best: String?
    /// The corner's change against the period's baseline (Progress's rule). Nil with nothing to compare.
    public let change: PercentChange?
    public let records: RepRecords
    /// Every session of it, the newest first.
    public let sessions: [ExerciseSession]
    /// Its graph is est. 1RM, its sessions' number est. 1RM; else Weight and RPE (rule 3).
    public let isMainLift: Bool

    /// The Sessions page's month cards: "November 2026" and its sessions, the newest first (turn 21: "month
    /// cards").
    public struct SessionMonth: Equatable, Sendable, Identifiable {
        public let title: String
        public let sessions: [ExerciseSession]
        public var id: String { title }
    }

    /// Every session by month, the newest first.
    public var months: [SessionMonth] {
        var months: [(month: Month, sessions: [ExerciseSession])] = []
        for session in sessions {
            let month = Month(containing: session.day)
            if months.last?.month == month {
                months[months.count - 1].sessions.append(session)
            } else {
                months.append((month, [session]))
            }
        }
        return months.map { SessionMonth(title: $0.month.title, sessions: $0.sessions) }
    }

    /// Page `index` of `chip` for `exercise`, 0 the latest; an index past the last page is the last.
    init(of exercise: Exercise, isMainLift: Bool, in history: ProgressHistory, chip: ProgressChip, index: Int) {
        let periods = ProgressPeriod.periods(
            of: chip, today: history.today, since: history.firstDay, runs: history.runs)
        let index = min(max(index, 0), periods.count - 1)
        let period = periods[index]
        label = period.label
        canGoBack = index < periods.count - 1
        canGoForward = index > 0
        self.isMainLift = isMainLift
        sessions = history.entries.compactMap { ExerciseSession(of: exercise.id, in: $0) }
        records = RepRecords(of: sessions, today: history.today)
        // Progress's tile, read the same way: a program's page is its run's sessions alone.
        let every = LiftSessions(of: exercise.id, in: history.entries)
        let own = { LiftSessions(of: exercise.id, in: history.entries(of: $0)) }
        now = (period.run.map(own) ?? every).estimatedMax(in: period.days).map { "\(Int($0.rounded()))" }
        // The earliest of the best on a tie: the day it was first lifted.
        let best = sessions.reversed().filter { $0.day <= period.days.upperBound }
            .reduce(nil as ExerciseSession?) { kept, next in
                (next.estimatedMax ?? 0) > (kept?.estimatedMax ?? 0) ? next : kept
            }
        self.best = best.flatMap { session in
            session.estimatedMax.map { "\(Int($0.rounded())) · \(session.day.monthAndDay)" }
        }
        change = every.change(on: chip, over: period, runs: history.runs, own: own).map(PercentChange.init)
    }
}
