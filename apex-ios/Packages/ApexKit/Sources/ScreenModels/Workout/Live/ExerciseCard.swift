import Foundation
import Training

/// An exercise's card in the live workout, as words: its name, the target line, the column headings and each
/// set's row. Design: APEX README, "Workout session, set rows" (four fixed columns; units in the heading, never in
/// a row) and the live demo's open card.
public nonisolated struct ExerciseCard: Equatable, Sendable {
    /// A set's row.
    public struct Row: Equatable, Sendable {
        public let number: Int
        /// "165", "162.5", or a distance alone, "250"; `emptyCell` for a weight still to fill in (a never-done
        /// exercise's); empty with no load column.
        public let load: String
        /// "8", "0:30", a carry's "60"; `emptyCell` for reps still to fill in; empty for a round of a circuit, which
        /// is a tick and no number, for a distance alone, whose meters are its load, and for a time not yet run.
        public let value: String
        public let look: SetLook
        /// It is the exercise's PR: the tag beside its reps (APEX README, "Workout session, PRs").
        public let isRecord: Bool
    }

    /// A weight or reps cell still to fill in: a dim dash (Ben, 2026-12-05: "A dash, as the mock", mock 4a of a
    /// workout without a program; it overrules workout-notes' "It should be empty").
    public static let emptyCell = "–"

    public let id: Exercise.ID
    public let name: String
    /// "for Barbell Row" under the name of an exercise swapped in, beside its Swapped tag (the live demo's
    /// `swapLine`). Nil for the plan's own and an added one.
    public let standsFor: String?
    /// The foot's middle pill: "Swap", "Undo swap" once swapped, nil once a set is logged or runs (a default: a
    /// swap would strand them). An added exercise offers Swap too, which replaces it (Ben, 2026-12-05: "Show Swap,
    /// as the mock", mock 4a of a workout without a program).
    public let swap: String?
    /// "RPE ≤ 8", "75% · RPE ≤ 7", "3 × 0:45 · RPE ≤ 8" for a set time, "RPE ≤ 8 · then 1 box jump", "per side". Nil
    /// when the program states none.
    public let target: String?
    /// "Weight" for an exercise that takes one, "Lb" for a carry, "Meters" for a distance alone; nil leaves the
    /// load column empty.
    public let loadHeading: String?
    /// "Reps", "Time", a carry's "Meters"; nil for a round and a distance alone.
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
    /// A tap on a set's numbers opens the set editor: sets of reps, a weight alone, a distance (Ben, 2026-12-01,
    /// decision 7: 4A), and a timed card's time (the time editor). A round has no number; a time that is not
    /// clocked (the Easy Run) is a tick.
    public let editsSets: Bool
    /// Its sets run on the card's clock: their control is ▶ and ■, not a tick (APEX README, "timed sets").
    public let isClocked: Bool
    /// Its RPE today, once rated.
    public let rating: Int?
    /// The progression prompt under the RPE row, or the line that replaced it once answered. Nil when nothing is
    /// offered.
    public let progression: ProgressionLine?
    /// Ben's note on it in this workout, as it reads, shown above the card's foot (the live demo's `e.note`). Nil
    /// with none.
    public let note: String?
    /// A set of it is a PR: the closed row carries the tag ahead of its tally.
    public var hasRecord: Bool { rows.contains(where: \.isRecord) }
    /// The RPE row under the last set: once every set is logged (APEX README, "RPE row").
    public var showsRating: Bool { isFinished }

    /// A swapped-in exercise's line: "for Barbell Row", and why where Ben said ("for Barbell Row · Machine busy",
    /// the live demo's `swapLine`). The card and Workout complete's Swapped say it alike.
    static func standsFor(_ replaced: Exercise, because reason: SwapReason?) -> String {
        (["for \(replaced.name)"] + [reason?.title].compactMap(\.self)).joined(separator: " · ")
    }

    /// `running` is the timed set running in the workout, if any: its row is drawn running. Its weights through
    /// `measures`, the Weight setting.
    init(_ entry: LiveWorkout.Entry, running: LiveWorkout.Running? = nil, note: String? = nil, measures: Measures) {
        let planned = entry.planned
        self.note = note
        id = planned.exercise.id
        name = planned.exercise.name
        standsFor = entry.replaced.map { Self.standsFor($0, because: entry.swapReason) }
        // A set running is the exercise's start, as one logged is (`LiveWorkout.untouched`).
        let isStarted = entry.isStarted || running?.exerciseID == entry.exercise.id
        swap = isStarted ? nil : (entry.replaced == nil ? "Swap" : "Undo swap")
        let toFailure = planned.amount == .toFailure
        // A set to failure has no cap to keep under: its target reads "To failure" (the live demo's Plank).
        let parts: [String?] = [
            toFailure ? SessionPlan.toFailureTarget : Self.setTime(entry),
            planned.percent.map { ProgressionText.percent($0) },
            toFailure ? nil : planned.rpeCap.map { "RPE ≤ \($0)" },
            planned.note,
            planned.perSide ? "per side" : nil,
        ]
        let words = parts.compactMap(\.self)
        target = words.isEmpty ? nil : words.joined(separator: " · ")
        let columns = Columns(entry, measures: measures)
        loadHeading = columns.loadHeading
        valueHeading = columns.valueHeading
        let next = entry.nextSet
        rows = entry.rows.map { row in
            Row(
                number: row.number,
                load: columns.load(row.values, isLogged: row.isLogged),
                value: columns.value(row.values, isLogged: row.isLogged),
                look: Self.look(row, next: next, running: running?.exerciseID == entry.exercise.id ? running : nil),
                isRecord: entry.isRecord(row.number)
            )
        }
        isFinished = entry.isFinished
        editsSets = columns.edits
        isClocked = entry.isClocked
        rating = entry.rpe
        progression = ProgressionLine(entry, measures: measures)
        let rated = entry.rpe.map { " · RPE \($0)" } ?? ""
        let count = "\(entry.rows.filter(\.isLogged).count)/\(entry.rows.count)"
        tally = isFinished ? "\(count) ✓\(rated)" : count
        memberTally = isFinished ? "✓\(rated)" : ""
        // An exercise added and never done says so (the live demo's "Never done, you fill in the first set").
        lastLine =
            entry.last.flatMap { Self.lastLine($0, takesWeight: planned.exercise.takesWeight, measures: measures) }
            ?? (entry.isAdded ? "Never done" : nil)
    }

    /// A row's look: logged, running, the next to log (none while another of its sets runs, as the demo's), or
    /// another.
    private static func look(_ row: LiveWorkout.Row, next: Int?, running: LiveWorkout.Running?) -> SetLook {
        if row.isLogged { return .logged }
        if let running { return running.number == row.number ? .running : .available }
        return row.number == next ? .next : .available
    }

    /// "Last 160 lb × 8 · 8 · 8 · 8 · RPE 8" (or "72.6 kg × 8 …"), "Last 8 · 8 · 7", "Last 70 lb × 0:45 · 0:45": each
    /// set's value, the weight written before the first set that has it and again wherever it changes.
    static func lastLine(_ last: LastTime, takesWeight: Bool, measures: Measures) -> String? {
        var weight: String?
        let sets = last.inOrder.map { set in
            let shown = value(set)
            guard takesWeight, let written = measures.weight(of: set), written != weight else { return shown }
            weight = written
            return "\(written) \(measures.weightUnit) × \(shown)"
        }
        let words = sets.filter { !$0.isEmpty } + (last.rpe.map { ["RPE \($0)"] } ?? [])
        return words.isEmpty ? nil : "Last " + words.joined(separator: " · ")
    }

    /// A clocked set time heading the target: "3 × 0:45", "0:45" for one set, as the live demo writes it ("3 ×
    /// 0:45 · RPE ≤ 8", "3 × 0:30 · RPE ≤ 7"); its demo writes sets of reps with the cap alone ("RPE ≤ 8"). Nil for
    /// any other work, and for a time not clocked (the Easy Run, whose card waits on its redesign).
    private static func setTime(_ entry: LiveWorkout.Entry) -> String? {
        let planned = entry.planned
        guard entry.isClocked, case .seconds(let seconds) = planned.amount else { return nil }
        let time = LiveWorkoutModel.clock(TimeInterval(seconds))
        return planned.sets == 1 ? time : "\(planned.sets) × \(time)"
    }

    /// "8", "0:30", "40".
    static func value(_ values: SetValues) -> String {
        if let reps = values.reps { return "\(reps)" }
        if let seconds = values.seconds { return LiveWorkoutModel.clock(TimeInterval(seconds)) }
        if let meters = values.meters { return "\(meters)" }
        return ""
    }
}

/// What a card's two middle columns hold, by what its sets are (APEX README, "set rows": units in the heading,
/// never in a row). A distance alone is in the load column, headed Meters, with nothing to its right; a weight
/// and a distance are Lb (or Kg), then Meters (Ben, 2026-12-01, decision 7: 1A and 2A). Meters stay meters under
/// either Distance setting (issue 262, 3).
private nonisolated struct Columns {
    private let takesWeight: Bool
    private let measures: Measures
    private let isDistanceAlone: Bool
    /// Its value column is Reps.
    private let countsReps: Bool
    let loadHeading: String?
    let valueHeading: String?
    /// A tap on its numbers opens the set editor (`ExerciseCard.editsSets`).
    let edits: Bool

    init(_ entry: LiveWorkout.Entry, measures: Measures) {
        self.measures = measures
        let planned = entry.planned
        takesWeight = planned.exercise.takesWeight
        let isDistance = entry.takesMeters
        isDistanceAlone = isDistance && !takesWeight
        if case .reps = planned.amount { countsReps = true } else { countsReps = false }
        edits =
            switch planned.amount {
            case .reps, .meters: true
            case .seconds, .toFailure: entry.isClocked
            case .round: false
            }
        loadHeading = isDistance ? (takesWeight ? measures.weightHeading : "Meters") : (takesWeight ? "Weight" : nil)
        valueHeading =
            switch planned.amount {
            case .reps: "Reps"
            case .seconds, .toFailure: "Time"
            case .meters: isDistanceAlone ? nil : "Meters"
            case .round: nil
            }
    }

    /// The weight, or a distance alone; a weight still to fill in, in a set not logged, the dash. A logged set kept
    /// with no weight (one brought over) stays empty.
    func load(_ values: SetValues, isLogged: Bool) -> String {
        if isDistanceAlone { return values.meters.map(String.init) ?? "" }
        guard takesWeight else { return "" }
        return measures.weight(of: values) ?? (isLogged ? "" : ExerciseCard.emptyCell)
    }

    /// The reps, time or a carry's meters; reps still to fill in, in a set not logged, the dash.
    func value(_ values: SetValues, isLogged: Bool) -> String {
        if isDistanceAlone { return "" }
        let value = ExerciseCard.value(values)
        return value.isEmpty && countsReps && !isLogged ? ExerciseCard.emptyCell : value
    }
}
