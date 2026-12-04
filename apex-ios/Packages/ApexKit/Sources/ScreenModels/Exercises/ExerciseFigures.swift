import Core
import Training

/// What History's one read says of each exercise: the last day it was logged and its best set (plan
/// 2026-12-02-all-exercises, rule 3). Worked out once a read, for every exercise.
package struct ExerciseFigures: Sendable {
    private var last: [Exercise.ID: Day] = [:]
    private var sets: [Exercise.ID: [SetValues]] = [:]
    private let measures: Measures

    /// `entries` newest first, as History reads them; a best weight shown through `measures`.
    init(_ entries: [HistoryEntry], measures: Measures) {
        self.measures = measures
        for entry in entries {
            for set in entry.record.sets where set.isLogged {
                if last[set.exerciseID] == nil { last[set.exerciseID] = entry.day }
                sets[set.exerciseID, default: []].append(set.values)
            }
        }
    }

    /// The last day `id` was logged; nil when never.
    func lastDay(of id: Exercise.ID) -> Day? { last[id] }

    func row(of exercise: Exercise, today: Day) -> ExerciseRow {
        ExerciseRow(
            id: exercise.id,
            name: exercise.name,
            line: last[exercise.id].map { Self.written($0, today: today) } ?? "Not logged yet",
            best: Self.best(of: sets[exercise.id] ?? [], in: measures)
        )
    }

    /// The heaviest weight, in `measures`' unit; with none, the most reps; then the longest time; then the longest
    /// distance, in meters under either Distance setting (issue 262, 3).
    package static func best(of sets: [SetValues], in measures: Measures) -> ExerciseRow.Best? {
        // The heaviest set, the first on a tie, with its kilograms as typed (issue 262, 4).
        if let heaviest = sets.filter({ $0.pounds != nil }).max(by: { $0.pounds ?? 0 < $1.pounds ?? 0 }),
            let weight = measures.weight(of: heaviest)
        {
            return .init(value: weight, unit: measures.weightUnit)
        }
        if let reps = sets.compactMap(\.reps).max() { return .init(value: "\(reps)", unit: "reps") }
        if let seconds = sets.compactMap(\.seconds).max() {
            return .init(value: LiveWorkoutModel.clock(Double(seconds)), unit: nil)
        }
        if let meters = sets.compactMap(\.meters).max() { return .init(value: "\(meters)", unit: "m") }
        return nil
    }

    /// Recent PRs' spelling: "Today", the weekday within the six days before today ("Mon"), else "Oct 29".
    package static func written(_ day: Day, today: Day) -> String {
        switch today.days(since: day) {
        case 0: "Today"
        case 1...6: day.weekday.short
        default: day.monthAndDay
        }
    }
}
