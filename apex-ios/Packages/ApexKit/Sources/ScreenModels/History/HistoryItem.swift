import Core
import Foundation
import Training

/// What History lists, newest first (the README's last "Data rules" bullet): a finished workout with the runs folded
/// into it (`CardioFold`), or a run on a day with no workout, on its own row.
nonisolated enum HistoryItem: Equatable, Sendable {
    case workout(HistoryEntry, cardio: [LoggedRun])
    /// `place`: the program run it is grouped in, the one its date falls in (History Demo `:268`). Nil: no program
    /// run has a workout to put it in.
    case run(LoggedRun, place: HistoryRun?)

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

    /// Where it is grouped: its workout's program run (nil without a program), or the run row's place.
    var place: HistoryRun? {
        switch self {
        case .workout(let entry, _): entry.ofRun
        case .run(_, let place): place
        }
    }

    /// What History groups it by: its program run's id; for a workout without a program, a group of those; for a
    /// run row no program run holds, a group of those.
    var groupID: String {
        switch self {
        case .workout(let entry, _): entry.ofRun?.id ?? Self.withoutProgram
        case .run(_, let place): place?.id ?? Self.runsAlone
        }
    }

    static let withoutProgram = "without-a-program"
    static let runsAlone = "runs"

    /// `entries` (newest first, `HistoryEntry.entries`) and `runs` (newest first, `RunLogStorage.loggedRuns()`) as
    /// History lists them, newest first: each run folded once over the whole read, before anything narrows it.
    static func items(of entries: [HistoryEntry], runs: [LoggedRun]) -> [Self] {
        let fold = CardioFold(runs: runs, workouts: entries.map(\.record))
        // Each program run once, newest first: the first of two started on one day is the one with newer workouts.
        var places: [HistoryRun] = []
        for place in entries.compactMap(\.ofRun) where !places.contains(where: { $0.id == place.id }) {
            places.append(place)
        }
        let workouts = entries.map { Self.workout($0, cardio: fold.runs(with: $0.record)) }
        let own = fold.ownDays.map { Self.run($0, place: place(of: $0.day, among: places)) }
        // A day has workouts or run rows, never both (the fold), so the stable sort keeps each day's own order.
        return (workouts + own).sorted { $0.day > $1.day }
    }

    /// The program run `day` falls in: the latest started on or before it (runs follow one another, so it is the one
    /// whose days hold it, or else the last before it: NEEDS BEN 2), else the oldest.
    private static func place(of day: Day, among places: [HistoryRun]) -> HistoryRun? {
        places.filter { $0.run.startedOn <= day }.max { $0.run.startedOn < $1.run.startedOn }
            ?? places.min { $0.run.startedOn < $1.run.startedOn }
    }
}
