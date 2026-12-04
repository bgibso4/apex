import Core
import Training

/// What History's one read says of each exercise: the last day it was logged, its best set (plan
/// 2026-12-02-all-exercises, rule 3), the sets of its last workout and how many workouts it was done in (Add
/// exercise's rows and orders). Worked out once a read, for every exercise.
package struct ExerciseFigures: Sendable {
    private var last: [Exercise.ID: Day] = [:]
    private var sets: [Exercise.ID: [SetValues]] = [:]
    private var lastSets: [Exercise.ID: [SetValues]] = [:]
    private var workouts: [Exercise.ID: Int] = [:]
    private let measures: Measures

    /// `entries` newest first, as History reads them; a best weight shown through `measures`.
    init(_ entries: [HistoryEntry], measures: Measures) {
        self.measures = measures
        for entry in entries {
            let logged = entry.record.sets.filter(\.isLogged).sorted { $0.number < $1.number }
            for set in logged {
                if last[set.exerciseID] == nil { last[set.exerciseID] = entry.day }
                sets[set.exerciseID, default: []].append(set.values)
            }
            for id in Set(logged.map(\.exerciseID)) {
                workouts[id, default: 0] += 1
                // Newest first: the first workout met is the last one.
                if lastSets[id] == nil { lastSets[id] = logged.filter { $0.exerciseID == id }.map(\.values) }
            }
        }
    }

    /// The last day `id` was logged; nil when never.
    func lastDay(of id: Exercise.ID) -> Day? { last[id] }

    /// The sets logged of `id` in the last workout that did it, in their order; empty when never.
    func lastSets(of id: Exercise.ID) -> [SetValues] { lastSets[id] ?? [] }

    /// How many workouts logged a set of `id`.
    func timesDone(_ id: Exercise.ID) -> Int { workouts[id] ?? 0 }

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
