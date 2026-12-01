import Foundation
import Training

/// An exercise's card in the live workout, as words: its name, the target line, the column headings and each
/// set's row. Design: APEX README, "Workout session, set rows" (four fixed columns; units in the heading, never in
/// a row) and the live demo's open card.
public nonisolated struct ExerciseCard: Equatable, Sendable {
    /// A set's row.
    public struct Row: Equatable, Sendable {
        public let number: Int
        /// "165", "162.5"; empty when there is no weight, or no load column (workout-notes: empty, never a dash).
        public let load: String
        /// "8", "0:30", "40"; empty for a round of a circuit, which is a tick and no number.
        public let value: String
        public let look: SetLook
    }

    public let id: Exercise.ID
    public let name: String
    /// "RPE ≤ 8", "75% · RPE ≤ 7", "RPE ≤ 8 · then 1 box jump", "per side". Nil when the program states none.
    public let target: String?
    /// "Weight" for an exercise that takes one; nil leaves the load column empty.
    public let loadHeading: String?
    /// "Reps", "Time", "Meters"; nil for a round.
    public let valueHeading: String?
    public let rows: [Row]
    /// "0/3", "4/4": logged of planned, on the closed row.
    public let tally: String
    public let isFinished: Bool

    init(_ entry: LiveWorkout.Entry) {
        let planned = entry.planned
        id = planned.exercise.id
        name = planned.exercise.name
        let parts: [String?] = [
            planned.percent.map { ProgressionText.percent($0) },
            planned.rpeCap.map { "RPE ≤ \($0)" },
            planned.note,
            planned.perSide ? "per side" : nil,
        ]
        let words = parts.compactMap(\.self)
        target = words.isEmpty ? nil : words.joined(separator: " · ")
        loadHeading = planned.exercise.takesWeight ? "Weight" : nil
        valueHeading =
            switch planned.amount {
            case .reps, nil: "Reps"
            case .seconds: "Time"
            case .meters: "Meters"
            case .round: nil
            }
        let next = entry.nextSet
        rows = entry.rows.map { row in
            Row(
                number: row.number,
                load: planned.exercise.takesWeight ? row.values.pounds.map(Self.pounds) ?? "" : "",
                value: Self.value(row.values),
                look: row.isLogged ? .logged : row.number == next ? .next : .available
            )
        }
        tally = "\(entry.rows.filter(\.isLogged).count)/\(entry.rows.count)"
        isFinished = entry.isFinished
    }

    /// "165", "162.5": pounds as entered, never rounded (Ben, 2026-12-01, 10).
    static func pounds(_ pounds: Double) -> String {
        pounds.formatted(.number.locale(.english).grouping(.never).precision(.fractionLength(0...2)))
    }

    /// "8", "0:30", "40".
    private static func value(_ values: SetValues) -> String {
        if let reps = values.reps { return "\(reps)" }
        if let seconds = values.seconds { return "\(seconds / 60):" + String(format: "%02d", seconds % 60) }
        if let meters = values.meters { return "\(meters)" }
        return ""
    }
}
