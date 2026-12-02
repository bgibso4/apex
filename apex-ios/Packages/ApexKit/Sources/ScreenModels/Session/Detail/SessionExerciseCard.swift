import Foundation
import Training

/// An exercise's card on Session detail, as words: its name, its target and RPE, the PR line, the column headings
/// and a row for each set logged. Design: session-decisions, Locked ("Exercise header", "Exercise sets", "PR line",
/// "Set columns" 7b and 8b, "Missed set"); the demo's `d_rex`.
public nonisolated struct SessionExerciseCard: Identifiable, Equatable, Sendable {
    /// A set logged.
    public struct Row: Identifiable, Equatable, Sendable {
        public let number: Int
        /// "45", "162.5"; a distance alone's meters. Nil for an exercise with no load column.
        public let load: String?
        /// "5", "45" (seconds), a carry's "40". Empty for a round, which is done and has no number.
        public let value: String
        /// Fewer reps than its target: the number alone, in grey ("Missed set").
        public let isShort: Bool

        public var id: Int { number }
    }

    public let id: Exercise.ID
    public let name: String
    /// "Target 4 × 5 · RPE 8", "Target 3 × 45 s", "Target 3 rounds".
    public let target: String
    /// "9", or the dash when it was not rated: at the card's top right, after "RPE".
    public let rpe: String
    /// "5-rep record · 45 lb", "Est. 1RM 209 lb · +6". Nil when it set no PR in this workout.
    public let record: String?
    /// "Weight", a carry's "Lb", a distance alone's "Meters". Nil drops the column, and the value sits beside the
    /// set's number (8b).
    public let loadHeading: String?
    /// "lb" after a weight, small. Nil for meters.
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

    /// The remove-exercise trash's question (the demo's).
    public var removeMessage: String { "Remove \(name) from this session? Its sets and note go with it." }

    /// `history` is what the exercise had done before this workout: an est. 1RM PR's gain is counted from it.
    init(_ entry: LiveWorkout.Entry, history: LiftHistory?) {
        let planned = entry.planned
        id = planned.exercise.id
        name = planned.exercise.name
        target = Self.target(planned)
        rpe = entry.rpe.map(String.init) ?? RunProgress.undated
        record = entry.record.map { Self.line(of: $0.kind, history: history) }
        let takesWeight = planned.exercise.takesWeight
        let isDistanceAlone = entry.takesMeters && !takesWeight
        loadHeading = entry.takesMeters ? (takesWeight ? "Lb" : "Meters") : (takesWeight ? "Weight" : nil)
        loadUnit = takesWeight && !entry.takesMeters ? "lb" : nil
        valueHeading =
            switch planned.amount {
            case .reps: "Reps"
            case .seconds: "Time"
            case .meters: isDistanceAlone ? nil : "Meters"
            case .round: nil
            }
        loadField = isDistanceAlone ? .meters : (takesWeight ? .pounds : nil)
        valueField =
            switch planned.amount {
            case .reps: .reps
            case .seconds: .seconds
            case .meters: isDistanceAlone ? nil : .meters
            case .round: nil
            }
        valueUnit = if case .seconds = planned.amount { "s" } else { nil }
        let targetReps: Int? = if case .reps(let reps) = planned.amount { reps } else { nil }
        rows = entry.rows.filter(\.isLogged).map { row in
            Self.row(row, takesWeight: takesWeight, isDistanceAlone: isDistanceAlone, target: targetReps)
        }
    }

    /// "Target 4 × 5 · RPE 8": the week's sets and reps, seconds or meters, and its RPE cap when it states one.
    private static func target(_ planned: PlannedExercise) -> String {
        let work =
            switch planned.amount {
            case .reps(let reps): "\(planned.sets) × \(reps)"
            case .seconds(let seconds): "\(planned.sets) × \(seconds) s"
            case .meters(let meters): "\(planned.sets) × \(meters) m"
            case .round: planned.sets == 1 ? "1 round" : "\(planned.sets) rounds"
            }
        return (["Target \(work)"] + (planned.rpeCap.map { ["RPE \($0)"] } ?? [])).joined(separator: " · ")
    }

    private static func row(_ row: LiveWorkout.Row, takesWeight: Bool, isDistanceAlone: Bool, target: Int?) -> Row {
        let values = row.values
        let load: String? =
            if isDistanceAlone {
                values.meters.map(String.init) ?? RunProgress.undated
            } else if takesWeight {
                values.pounds.map(ExerciseCard.pounds) ?? RunProgress.undated
            } else {
                nil
            }
        return Row(
            number: row.number,
            load: load,
            value: isDistanceAlone ? "" : (values.reps ?? values.seconds ?? values.meters).map(String.init) ?? "",
            isShort: target.map { (values.reps ?? 0) < $0 } ?? false
        )
    }

    /// "5-rep record · 45 lb"; "Est. 1RM 209 lb · +6", the gain over the est. 1RM before, both in whole pounds.
    private static func line(of kind: PersonalRecord.Kind, history: LiftHistory?) -> String {
        switch kind {
        case .estimatedMax(let pounds):
            let now = Int(pounds.rounded())
            let gain = history?.estimatedMax.map { now - Int($0.rounded()) }
            return "Est. 1RM \(now) lb" + (gain.map { " · +\($0)" } ?? "")
        case .reps(let count, let pounds):
            return "\(count)-rep record · \(ExerciseCard.pounds(pounds)) lb"
        }
    }
}
