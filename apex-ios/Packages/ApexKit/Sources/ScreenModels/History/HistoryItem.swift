import Core
import Foundation
import Training

/// What History lists, newest first (the README's last "Data rules" bullet): a finished workout with the runs folded
/// into it (`CardioFold`), or a run on a day with no workout, on its own row.
public nonisolated enum HistoryItem: Equatable, Sendable {
    /// The program run a run row is grouped in: the one its date falls in (History Demo `:268`).
    public struct Place: Equatable, Sendable {
        /// The run's stored id (`HistoryEntry.runID`).
        let runID: String
        let program: Program
        let run: ProgramRun
    }

    case workout(HistoryEntry, cardio: [LoggedRun])
    /// Nil `place`: no program run has a workout to put it in.
    case run(LoggedRun, place: Place?)

    /// The day it counts for.
    var day: Day {
        switch self {
        case .workout(let entry, _): entry.day
        case .run(let run, _): run.day
        }
    }

    /// Its workout, for a workout's item.
    var entry: HistoryEntry? {
        if case .workout(let entry, _) = self { entry } else { nil }
    }

    /// Where it is grouped: its workout's program run, or the run row's place.
    var place: Place? {
        switch self {
        case .workout(let entry, _): Place(runID: entry.runID, program: entry.program, run: entry.run)
        case .run(_, let place): place
        }
    }

    /// `entries` (newest first, `HistoryEntry.entries`) and `runs` (newest first, `RunLogStorage.loggedRuns()`) as
    /// History lists them, newest first: each run folded once over the whole read, before anything narrows it.
    static func items(of entries: [HistoryEntry], runs: [LoggedRun]) -> [Self] {
        let fold = CardioFold(runs: runs, workouts: entries.map(\.record))
        // Each program run once, newest first: the first of two started on one day is the one with newer workouts.
        var places: [Place] = []
        for entry in entries where !places.contains(where: { $0.runID == entry.runID }) {
            places.append(Place(runID: entry.runID, program: entry.program, run: entry.run))
        }
        let workouts = entries.map { Self.workout($0, cardio: fold.runs(with: $0.record)) }
        let own = fold.ownDays.map { Self.run($0, place: place(of: $0.day, among: places)) }
        // A day has workouts or run rows, never both (the fold), so the stable sort keeps each day's own order.
        return (workouts + own).sorted { $0.day > $1.day }
    }

    /// The program run `day` falls in: the latest started on or before it (runs follow one another, so it is the one
    /// whose days hold it, or else the last before it: NEEDS BEN 2), else the oldest.
    private static func place(of day: Day, among places: [Place]) -> Place? {
        places.filter { $0.run.startedOn <= day }.max { $0.run.startedOn < $1.run.startedOn }
            ?? places.min { $0.run.startedOn < $1.run.startedOn }
    }
}
