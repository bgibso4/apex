/// What a week asks of an exercise whose work is written out set by set: so many sets, each of one amount. A main
/// lift's work is a share of its est. 1RM instead (`MainLift.Work`).
public struct SetWork: Equatable, Sendable {
    /// What one set is.
    public enum Amount: Equatable, Sendable {
        case reps(Int)
        /// A hold, or a run: so many seconds.
        case seconds(Int)
        /// A carry, a sprint, an erg: so many meters.
        case meters(Int)
    }

    public let sets: Int
    public let amount: Amount

    public init(sets: Int, _ amount: Amount) {
        self.sets = sets
        self.amount = amount
    }
}
