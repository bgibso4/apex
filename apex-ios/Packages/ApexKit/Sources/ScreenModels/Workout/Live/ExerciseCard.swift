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
    /// "Last 160 lb × 8 · 8 · 8 · 8 · RPE 8": what was done the last time, after the target (5A). Nil the first
    /// time.
    public let lastLine: String?
    /// "0/3", "4/4 ✓", "4/4 ✓ · RPE 8": logged of planned, on the closed row.
    public let tally: String
    /// A superset's member closed: "✓", "✓ · RPE 7" once finished, else nothing (the live demo's members).
    public let memberTally: String
    public let isFinished: Bool
    /// A tap on a set's numbers opens the set editor: sets of reps, and a weight alone. A time's editor comes with
    /// timed sets; a distance waits for its mock (7); a round has no number.
    public let editsSets: Bool
    /// Its RPE today, once rated.
    public let rating: Int?
    /// The RPE row under the last set: once every set is logged (APEX README, "RPE row").
    public var showsRating: Bool { isFinished }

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
        isFinished = entry.isFinished
        editsSets =
            switch planned.amount {
            case .reps, nil: true
            case .seconds, .meters, .round: false
            }
        rating = entry.rpe
        let rated = entry.rpe.map { " · RPE \($0)" } ?? ""
        let count = "\(entry.rows.filter(\.isLogged).count)/\(entry.rows.count)"
        tally = isFinished ? "\(count) ✓\(rated)" : count
        memberTally = isFinished ? "✓\(rated)" : ""
        lastLine = entry.last.flatMap { Self.lastLine($0, takesWeight: planned.exercise.takesWeight) }
    }

    /// "Last 160 lb × 8 · 8 · 8 · 8 · RPE 8", "Last 8 · 8 · 7", "Last 70 lb × 0:45 · 0:45": each set's value, the
    /// weight written before the first set that has it and again wherever it changes.
    static func lastLine(_ last: LastTime, takesWeight: Bool) -> String? {
        var weight: Double?
        let sets = last.inOrder.map { set in
            let shown = value(set)
            guard takesWeight, let pounds = set.pounds, pounds != weight else { return shown }
            weight = pounds
            return "\(Self.pounds(pounds)) lb × \(shown)"
        }
        let words = sets.filter { !$0.isEmpty } + (last.rpe.map { ["RPE \($0)"] } ?? [])
        return words.isEmpty ? nil : "Last " + words.joined(separator: " · ")
    }

    /// "165", "162.5": pounds as entered, never rounded (Ben, 2026-12-01, 10).
    public static func pounds(_ pounds: Double) -> String {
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
