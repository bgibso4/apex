/// What one week of a program asks of an exercise in a session.
public struct PlannedExercise: Equatable, Sendable {
    public let exercise: Exercise
    public let sets: Int
    /// What each set is. Nil in a week that tests a main lift: it is worked up to, and plans nothing.
    public let amount: SetWork.Amount?
    /// A main lift's share of its est. 1RM: `72.5` is 72.5%. Nil for anything else, and in a week that tests.
    public let percent: Double?
    /// The hardest it should feel: the week's for a main lift, the block's for an accessory. Nil when the program
    /// states none (a deload's accessories, and work that follows no scheme).
    public let rpeCap: Int?

    public init(exercise: Exercise, sets: Int, amount: SetWork.Amount?, percent: Double? = nil, rpeCap: Int? = nil) {
        self.exercise = exercise
        self.sets = sets
        self.amount = amount
        self.percent = percent
        self.rpeCap = rpeCap
    }
}
