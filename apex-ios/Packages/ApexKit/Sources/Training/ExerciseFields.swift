/// An exercise as New exercise's and Edit exercise's form give it to storage: everything Ben chose, without its id.
public struct ExerciseFields: Hashable, Sendable {
    public let name: String
    public let muscles: Set<Muscle>
    public let equipment: Equipment?
    public let liftType: LiftType
    /// Pounds, 2.5, 5 or 10; seconds for a timed exercise, 5, 10 or 15.
    public let progressionStep: Double
    public let note: String?
    /// How a set of it is counted, as Ben picked it; nil when he has not, "as the library says" for a built-in.
    public let countedBy: Exercise.CountedBy?
    /// What weight a set of it takes, as Ben picked it; nil when he has not.
    public let weight: Exercise.Weight?

    public init(
        name: String,
        muscles: Set<Muscle> = [],
        equipment: Equipment? = nil,
        liftType: LiftType = .automatic,
        progressionStep: Double = 5,
        note: String? = nil,
        countedBy: Exercise.CountedBy? = nil,
        weight: Exercise.Weight? = nil
    ) {
        self.name = name
        self.muscles = muscles
        self.equipment = equipment
        self.liftType = liftType
        self.progressionStep = progressionStep
        self.note = note
        self.countedBy = countedBy
        self.weight = weight
    }

    /// How a set of one Ben added is counted: his pick, else reps, as every added exercise was before the store
    /// kept it (build plan step 2). It has no library to fall back on.
    package var addedCountedBy: Exercise.CountedBy { countedBy ?? .reps }

    /// What weight a set of one Ben added takes: his pick, else none for Bodyweight and the whole load otherwise,
    /// as before the store kept it.
    package var addedWeight: Exercise.Weight { weight ?? (equipment == .bodyweight ? .none : .whole) }
}
