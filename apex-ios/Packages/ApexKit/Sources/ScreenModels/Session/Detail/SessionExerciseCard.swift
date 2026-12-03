import Foundation
import Training

/// An exercise's card on Session detail, as words: its name, its target and RPE, the column headings and a row for
/// each set logged, the set that earned a PR tagged. Design: session-decisions, Locked ("Exercise header",
/// "Exercise sets", "Set columns" 7b and 8b, "Missed set"); the demo's `d_rex`. The PR is the live workout's tag on
/// its set and not the demo's line under the target (Ben, 2026-12-01: "It should be on the row that earns the PR").
public nonisolated struct SessionExerciseCard: Identifiable, Equatable, Sendable {
    /// A set logged.
    public struct Row: Identifiable, Equatable, Sendable {
        public let number: Int
        /// "45", "162.5" (or in kilograms, "20.4"); a distance alone's meters. Nil for an exercise with no load column.
        public let load: String?
        /// "5", "45" (seconds), a carry's "40". Empty for a round, which is done and has no number.
        public let value: String
        /// Fewer reps than its target: the number alone, in grey ("Missed set").
        public let isShort: Bool
        /// The set that earned the exercise's PR in this workout: it carries the PR tag, as in the live workout.
        public let isRecord: Bool

        public var id: Int { number }
    }

    public let id: Exercise.ID
    public let name: String
    /// The exercise, whose Exercise detail the card opens on the read page.
    public let exercise: Exercise
    /// "Target 4 × 5 · RPE 8", "Target 3 × 45 s", "Target 3 rounds".
    public let target: String
    /// "9", or the dash when it was not rated: at the card's top right, after "RPE".
    public let rpe: String
    /// "Weight", a carry's "Lb" or "Kg", a distance alone's "Meters". Nil drops the column, and the value sits beside the
    /// set's number (8b).
    public let loadHeading: String?
    /// "lb" or "kg" after a weight, small. Nil for meters.
    public let loadUnit: String?
    /// "Reps", "Time", a carry's "Meters". Nil for a round and a distance alone.
    public let valueHeading: String?
    /// "s" after a time, small.
    public let valueUnit: String?
    public let rows: [Row]
    /// The number Edit session's load column edits: pounds, or a distance alone's meters. Nil with no load column.
    public let loadField: SetField?
    /// The number its value column edits. Nil for a round and a distance alone.
    public let valueField: SetField?
    /// Its note, at the card's foot; nil draws no foot.
    public let note: String?

    /// The remove-exercise trash's question (the demo's).
    public var removeMessage: String { "Remove \(name) from this session? Its sets and note go with it." }

    /// Its weights are shown through `measures`, in the Weight setting.
    init(_ entry: LiveWorkout.Entry, note: String?, _ measures: Measures) {
        let planned = entry.planned
        self.note = note
        id = planned.exercise.id
        name = planned.exercise.name
        exercise = planned.exercise
        target = Self.target(planned)
        rpe = entry.rpe.map(String.init) ?? RunProgress.undated
        let takesWeight = planned.exercise.takesWeight
        let isDistanceAlone = entry.takesMeters && !takesWeight
        loadHeading =
            entry.takesMeters ? (takesWeight ? measures.weightHeading : "Meters") : (takesWeight ? "Weight" : nil)
        loadUnit = takesWeight && !entry.takesMeters ? measures.weightUnit : nil
        valueHeading =
            switch planned.amount {
            case .reps: "Reps"
            case .seconds, .toFailure: "Time"
            case .meters: isDistanceAlone ? nil : "Meters"
            case .round: nil
            }
        loadField = isDistanceAlone ? .meters : (takesWeight ? .pounds : nil)
        valueField =
            switch planned.amount {
            case .reps: .reps
            case .seconds, .toFailure: .seconds
            case .meters: isDistanceAlone ? nil : .meters
            case .round: nil
            }
        valueUnit = planned.amount.isTimed ? "s" : nil
        let targetReps: Int? = if case .reps(let reps) = planned.amount { reps } else { nil }
        let load: (SetValues) -> String? = { values in
            if isDistanceAlone { return values.meters.map(String.init) ?? RunProgress.undated }
            return takesWeight ? values.pounds.map(measures.weight) ?? RunProgress.undated : nil
        }
        rows = entry.rows.filter(\.isLogged).map { row in
            Self.row(
                row,
                load: load,
                isDistanceAlone: isDistanceAlone,
                target: targetReps,
                isRecord: entry.isRecord(row.number))
        }
    }

    /// "Target 4 × 5 · RPE 8": the week's sets and reps, seconds or meters, and its RPE cap when it states one.
    private static func target(_ planned: PlannedExercise) -> String {
        let work =
            switch planned.amount {
            case .reps(let reps): "\(planned.sets) × \(reps)"
            case .seconds(let seconds): "\(planned.sets) × \(seconds) s"
            case .toFailure: "\(planned.sets) × \(SessionPlan.toFailure)"
            case .meters(let meters): "\(planned.sets) × \(meters) m"
            case .round: planned.sets == 1 ? "1 round" : "\(planned.sets) rounds"
            }
        return (["Target \(work)"] + (planned.rpeCap.map { ["RPE \($0)"] } ?? [])).joined(separator: " · ")
    }

    private static func row(
        _ row: LiveWorkout.Row, load: (SetValues) -> String?, isDistanceAlone: Bool, target: Int?, isRecord: Bool
    ) -> Row {
        let values = row.values
        return Row(
            number: row.number,
            load: load(values),
            value: isDistanceAlone ? "" : (values.reps ?? values.seconds ?? values.meters).map(String.init) ?? "",
            isShort: target.map { (values.reps ?? 0) < $0 } ?? false,
            isRecord: isRecord
        )
    }
}
