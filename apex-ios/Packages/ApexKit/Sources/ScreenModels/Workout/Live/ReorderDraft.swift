import Training

/// Reorder, in place on the Exercises part: the slots finished, which keep their places, and the rest in the order
/// Ben drags them to, the screen's until ✓ keeps it. Design: the live demo's Reorder (`openReorder`, `reDone`;
/// workout-decisions turn 416, Locked: no undo toast, since nothing is final until ✓ and ✕ brings everything back),
/// drawn on the screen itself and not in a sheet (Ben, 2026-12-22).
public struct ReorderDraft: Equatable, Sendable {
    /// A slot's row: an exercise, or a superset as one row with its members under its name.
    public struct Row: Equatable, Sendable, Identifiable {
        /// The slot's id (`LiveWorkout.Slot.id`).
        public let id: Exercise.ID
        /// "Barbell Row", or "Superset".
        public let name: String
        /// A superset's members, "Plyo Push-up · Copenhagen Plank". Nil for an exercise.
        public let members: String?
        /// What a finished row says at its right: "4/4 ✓", "✓ 3 rounds". Nil while it has sets to log.
        public let tally: String?
        /// Ben added it (Add exercise) and nothing of it is logged or running: the bin takes it out of the workout
        /// at ✓, never a set he logged.
        public let canBin: Bool
    }

    /// Done: grey, not movable.
    public let done: [Row]
    /// Remaining: in the order dragged so far.
    public private(set) var remaining: [Row]
    /// The added exercises the bin took out: ✓ removes them from the workout.
    public private(set) var binned: [Exercise.ID] = []

    /// The draft as `workout` stands: `roundNote` says a finished superset's tally, as its heading does.
    init(_ workout: LiveWorkout, roundNote: (Int) -> RoundNote) {
        let entries = Dictionary(
            workout.exercises.map { ($0.exercise.id, $0) }, uniquingKeysWith: { first, _ in first })
        let rows = workout.slots.map { slot in
            let members = slot.members.compactMap { entries[$0] }
            let tally: String? =
                if !slot.isFinished { nil } else if let place = slot.superset { roundNote(place).text } else {
                    members.first.map { "\($0.rows.count)/\($0.rows.count) ✓" }
                }
            return (
                slot.isFinished,
                Row(
                    id: slot.id,
                    name: slot.superset == nil ? members.first?.exercise.name ?? "" : "Superset",
                    members: slot.superset == nil ? nil : members.map(\.exercise.name).joined(separator: " · "),
                    tally: tally,
                    canBin: slot.superset == nil && members.first.map(\.isAdded) == true
                        && members.first?.isStarted == false && workout.running?.exerciseID != slot.id)
            )
        }
        done = rows.filter(\.0).map(\.1)
        remaining = rows.filter { !$0.0 }.map(\.1)
    }

    /// The bin on an added row: it leaves Remaining, and the workout at ✓.
    public mutating func bin(_ id: Exercise.ID) {
        guard let index = remaining.firstIndex(where: { $0.id == id && $0.canBin }) else { return }
        remaining.remove(at: index)
        binned.append(id)
    }

    /// A row dropped: it takes place `index` among the remaining, the rows between moving up or down one.
    public mutating func move(_ id: Exercise.ID, to index: Int) {
        guard let from = remaining.firstIndex(where: { $0.id == id }) else { return }
        let row = remaining.remove(at: from)
        remaining.insert(row, at: min(max(index, 0), remaining.count))
    }
}
