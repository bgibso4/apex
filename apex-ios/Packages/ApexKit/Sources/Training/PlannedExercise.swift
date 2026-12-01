/// What one week of a program asks of an exercise in a session.
public struct PlannedExercise: Equatable, Sendable {
    public let exercise: Exercise
    public let sets: Int
    /// What each set is. A week that tests a main lift plans its heavy single as one rep (issue 152, 10).
    public let amount: SetWork.Amount
    /// A main lift's share of its est. 1RM: `72.5` is 72.5%. Nil for anything else, and in a week that tests.
    public let percent: Double?
    /// The hardest it should feel: the week's for a main lift, the block's for an accessory. Nil when the program
    /// states none (a deload's accessories, and work that follows no scheme).
    public let rpeCap: Int?
    /// The program's words for the target line (`SessionExercise.note`).
    public let note: String?
    /// Each set is done once a side (`SessionExercise.perSide`).
    public let perSide: Bool
    /// A week that tests a main lift: one set of one rep, worked up to. A session's plan says "Heavy single".
    public let isHeavySingle: Bool

    public init(
        exercise: Exercise,
        sets: Int,
        amount: SetWork.Amount,
        percent: Double? = nil,
        rpeCap: Int? = nil,
        note: String? = nil,
        perSide: Bool = false,
        isHeavySingle: Bool = false
    ) {
        self.exercise = exercise
        self.sets = sets
        self.amount = amount
        self.percent = percent
        self.rpeCap = rpeCap
        self.note = note
        self.perSide = perSide
        self.isHeavySingle = isHeavySingle
    }
}
