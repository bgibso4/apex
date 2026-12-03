/// An exercise as New exercise's and Edit exercise's form give it to storage: everything Ben chose, without its id.
public struct ExerciseFields: Hashable, Sendable {
    public let name: String
    public let muscles: Set<Muscle>
    public let equipment: Equipment?
    public let liftType: LiftType
    /// Pounds, 2.5, 5 or 10; seconds for a timed exercise, 5, 10 or 15.
    public let progressionStep: Double
    public let note: String?

    public init(
        name: String,
        muscles: Set<Muscle> = [],
        equipment: Equipment? = nil,
        liftType: LiftType = .automatic,
        progressionStep: Double = 5,
        note: String? = nil
    ) {
        self.name = name
        self.muscles = muscles
        self.equipment = equipment
        self.liftType = liftType
        self.progressionStep = progressionStep
        self.note = note
    }
}
