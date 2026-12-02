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
    /// The muscles it moves as a primary mover (the summary's Body part balance). A run moves none.
    public let muscles: Set<Muscle>
    /// The parts of the body it trains, its muscles' groups (History's Body part filter).
    public var bodyParts: Set<BodyPart> { Set(muscles.map(\.bodyPart)) }

    /// What the progression prompt adds when a session felt easy and takes off when two felt hard: 5 lb, the
    /// design's default (APEX README, "Editing an exercise", Progression step). Edit exercise is not built.
    public var progressionStep: Double { 5 }

    public init(
        id: String, name: String, takesWeight: Bool = false, timing: Timing? = nil, trains muscles: Set<Muscle> = []
    ) {
        self.id = id
        self.name = name
        self.takesWeight = takesWeight
        self.timing = timing
        self.muscles = muscles
    }
}
