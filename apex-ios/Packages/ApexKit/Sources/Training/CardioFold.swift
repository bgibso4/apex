import Core
import Foundation

/// Where each logged run shows (APEX README, "Data rules", last bullet; owner 2026-11-25): a run on a day with a
/// finished workout goes with that day's first workout (History folds it into the row, Calendar puts it on the
/// card); a run on a day with none keeps its own row. Every run lands exactly once, so a run never shows twice.
///
/// Made over the whole read, before any pill, search or filter narrows it, so narrowing never moves a run.
///
/// The rule's other half, "unless one has that cardio prescribed, then that one", has nothing to match today: no
/// session prescribes a logged run. Once one can, the day's workouts are tested for it ahead of "first" in `init`.
public struct CardioFold: Sendable {
    /// The workout each day's runs go with: the one started first that day, in its own zone.
    private let firsts: [Day: WorkoutRecord]
    /// Each day's runs, in the order logged (oldest first).
    private let byDay: [Day: [LoggedRun]]
    /// The runs on a day with no finished workout, newest first.
    public let ownDays: [LoggedRun]

    /// `runs` in the read's order (`RunLogStorage.loggedRuns()`, newest first); `workouts` finished.
    public init(runs: [LoggedRun], workouts: [WorkoutRecord]) {
        firsts = Dictionary(grouping: workouts, by: \.day).compactMapValues { day in
            day.min { ($0.startedAt, $0.id?.uuidString ?? "") < ($1.startedAt, $1.id?.uuidString ?? "") }
        }
        let firsts = firsts
        byDay = Dictionary(grouping: runs.reversed(), by: \.day)
        ownDays = runs.filter { firsts[$0.day] == nil }
    }

    /// The day's runs, oldest first, when `workout` is that day's first (by its stored id, so a record read
    /// elsewhere matches); none otherwise.
    public func runs(with workout: WorkoutRecord) -> [LoggedRun] {
        guard let id = workout.id, firsts[workout.day]?.id == id else { return [] }
        return runs(on: workout.day)
    }

    /// Every run on `day`, oldest first: a day with no workout shows them on its own card.
    public func runs(on day: Day) -> [LoggedRun] {
        byDay[day] ?? []
    }
}
