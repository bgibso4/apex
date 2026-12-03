import Observation
import Training

/// New exercise's and Edit exercise's form, as it is being filled in (APEX README, "Editing an exercise": Name, Body
/// part, Equipment, Lift type, Progression step, Note). One draft for both sheets: New exercise's is Edit's, empty
/// (exercises-decisions r9a).
@Observable public final class ExerciseDraft {
    public var name: String
    /// The Body part pills: the app's muscles (all-exercises plan, rule 8), any number.
    public private(set) var muscles: Set<Muscle>
    /// Nil until one is chosen from the menu.
    public var equipment: Equipment?
    public var liftType: LiftType
    /// Pounds, or seconds for a timed exercise.
    public var progressionStep: Double
    public var note: String
    /// A timed exercise's step is seconds: 5 · 10 · 15 sec (Exercise turn 35b).
    public let isTimed: Bool

    /// The draft of `fields`; with none, the empty form New exercise opens on (5 lb, Automatic).
    public init(_ fields: ExerciseFields? = nil, isTimed: Bool = false) {
        name = fields?.name ?? ""
        muscles = fields?.muscles ?? []
        equipment = fields?.equipment
        liftType = fields?.liftType ?? .automatic
        progressionStep = fields?.progressionStep ?? 5
        note = fields?.note ?? ""
        self.isTimed = isTimed
    }

    /// ✓ is blue: the name holds more than spaces.
    public var canSave: Bool { !Self.trimmed(name).isEmpty }

    /// Progression step's segments: pounds, or seconds for a timed exercise.
    public var steps: [(title: String, value: Double)] {
        isTimed ? [("5 sec", 5), ("10 sec", 10), ("15 sec", 15)] : [("2.5 lb", 2.5), ("5 lb", 5), ("10 lb", 10)]
    }

    public func toggle(_ muscle: Muscle) {
        if muscles.contains(muscle) { muscles.remove(muscle) } else { muscles.insert(muscle) }
    }

    /// What ✓ keeps: the name and the note trimmed, a note of only spaces none.
    public var fields: ExerciseFields {
        let note = Self.trimmed(note)
        return ExerciseFields(
            name: Self.trimmed(name),
            muscles: muscles,
            equipment: equipment,
            liftType: liftType,
            progressionStep: progressionStep,
            note: note.isEmpty ? nil : note
        )
    }

    private static func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
}
