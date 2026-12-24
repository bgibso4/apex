/// An exercise the app knows by name: what a session of a program lists, and, for a main lift, what an est. 1RM
/// belongs to. A lift, a carry, a hold and a run are all one.
public struct Exercise: Identifiable, Hashable, Sendable {
    /// How a timed set of it is clocked in the live workout (`CountedBy.time`), and the step its time moves by in the
    /// time editor (workout-notes, "Timed sets": "Seconds move in steps of 5 for holds and carries and 1 for other
    /// timed work. This is a property of the exercise").
    public enum Timing: Hashable, Sendable {
        /// A hold or a carry: by 5 seconds.
        case hold
        /// Other timed work (a mobility flow): by 1 second.
        case work

        /// The seconds the time editor's wheel moves by.
        public var step: Int {
            switch self {
            case .hold: 5
            case .work: 1
            }
        }
    }

    /// The exercise's name in lowercase with hyphens. It is what the database keeps, so it stays as it is when a
    /// name changes.
    public let id: String
    public let name: String
    /// How a set of it is counted: written in code for a built-in; reps for one Ben added, until the store keeps it.
    public let countedBy: CountedBy
    /// What weight a set of it takes: written in code for a built-in; for one Ben added, none when its equipment is
    /// Bodyweight and the whole load otherwise, until the store keeps it.
    public let weight: Weight
    /// The muscles it moves as a primary mover (the summary's Body part balance). A run moves none.
    public let muscles: Set<Muscle>
    /// The parts of the body it trains, its muscles' groups (History's Body part filter).
    public var bodyParts: Set<BodyPart> { Set(muscles.map(\.bodyPart)) }

    /// What it is done with (All exercises' filter): written by hand for a built-in, as its muscles are; Ben's
    /// pick for one he added, which may be none.
    public let equipment: Equipment?
    /// What New exercise's Lift type said of one Ben added; nil for a built-in, which is a main lift when one of
    /// the app's programs has it as one, but for Deadlift, a main lift that no program holds (Ben, 2026-12-22: "yes
    /// it should be a main lift").
    public let liftType: LiftType?
    /// What the progression prompt adds when a session felt easy and takes off when two felt hard: 5 lb, the
    /// design's default (APEX README, "Editing an exercise", Progression step), or what New exercise chose.
    public let progressionStep: Double
    /// New exercise's or Edit exercise's note: Exercise detail's Note card. A built-in has none until edited.
    public let note: String?

    public init(
        id: String,
        name: String,
        countedBy: CountedBy = .reps,
        weight: Weight = .none,
        trains muscles: Set<Muscle> = [],
        equipment: Equipment? = nil,
        liftType: LiftType? = nil,
        progressionStep: Double = 5,
        note: String? = nil
    ) {
        self.id = id
        self.name = name
        self.countedBy = countedBy
        self.weight = weight
        self.muscles = muscles
        self.equipment = equipment
        self.liftType = liftType
        self.progressionStep = progressionStep
        self.note = note
    }
}
