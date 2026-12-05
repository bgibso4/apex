/// An exercise the app knows by name: what a session of a program lists, and, for a main lift, what an est. 1RM
/// belongs to. A lift, a carry, a hold and a run are all one.
public struct Exercise: Identifiable, Hashable, Sendable {
    /// How a timed set of it is clocked in the live workout, and the step its time moves by in the time editor
    /// (workout-notes, "Timed sets": "Seconds move in steps of 5 for holds and carries and 1 for other timed work.
    /// This is a property of the exercise").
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

    /// What a weight of it weighs: the whole load, or a load added to Ben's body (a weighted pull-up's plate).
    public enum Load: Hashable, Sendable {
        /// The weight is all of it: a bar, a dumbbell, a machine's stack.
        case total
        /// The weight is added to the body (Ben, 2026-12-05, issue 375: "Added weight, +29 lb"). Stored as the
        /// plate alone, as any weight is; only how a plan or a record writes it differs ("+29 lb").
        case added
    }

    /// The exercise's name in lowercase with hyphens. It is what the database keeps, so it stays as it is when a
    /// name changes.
    public let id: String
    public let name: String
    /// A set of it is done with a weight, which the live workout asks for before its first set is logged. A
    /// bodyweight, timed or distance exercise takes none, and its load column is empty.
    public let takesWeight: Bool
    /// Its timed sets run on the card's clock (▶, ■). Nil for one that is not clocked: a run inside a workout is
    /// a planned time and a tick until Ben decides it (the Easy Run).
    public let timing: Timing?
    /// Whether its weight is the whole load or added to the body. A property of the exercise, as `takesWeight` is:
    /// written in code for a built-in, never stored.
    public let load: Load
    /// The muscles it moves as a primary mover (the summary's Body part balance). A run moves none.
    public let muscles: Set<Muscle>
    /// The parts of the body it trains, its muscles' groups (History's Body part filter).
    public var bodyParts: Set<BodyPart> { Set(muscles.map(\.bodyPart)) }

    /// What it is done with (All exercises' filter): written by hand for a built-in, as its muscles are; Ben's
    /// pick for one he added, which may be none.
    public let equipment: Equipment?
    /// What New exercise's Lift type said of one Ben added; nil for a built-in, which is a main lift when one of
    /// the app's programs has it as one.
    public let liftType: LiftType?
    /// What the progression prompt adds when a session felt easy and takes off when two felt hard: 5 lb, the
    /// design's default (APEX README, "Editing an exercise", Progression step), or what New exercise chose.
    public let progressionStep: Double
    /// New exercise's or Edit exercise's note: Exercise detail's Note card. A built-in has none until edited.
    public let note: String?

    public init(
        id: String,
        name: String,
        takesWeight: Bool = false,
        timing: Timing? = nil,
        load: Load = .total,
        trains muscles: Set<Muscle> = [],
        equipment: Equipment? = nil,
        liftType: LiftType? = nil,
        progressionStep: Double = 5,
        note: String? = nil
    ) {
        self.id = id
        self.name = name
        self.takesWeight = takesWeight
        self.timing = timing
        self.load = load
        self.muscles = muscles
        self.equipment = equipment
        self.liftType = liftType
        self.progressionStep = progressionStep
        self.note = note
    }
}
