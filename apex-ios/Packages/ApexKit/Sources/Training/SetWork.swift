/// What a week asks of an exercise whose work is written out set by set: so many sets, each of one amount. A main
/// lift's work is a share of its est. 1RM instead (`MainLift.Work`).
public struct SetWork: Equatable, Sendable {
    /// What one set is.
    public enum Amount: Equatable, Sendable {
        case reps(Int)
        /// A hold, or a run: so many seconds.
        case seconds(Int)
        /// A hold to failure: a timed set with no time to reach, its clock counting up until he stops (the live
        /// demo's "Plank, to failure"; workout-notes, "Timed sets").
        case toFailure
        /// A carry, a sprint, an erg: so many meters.
        case meters(Int)
        /// A round of work he picks on the day (his Core Circuit): a tick, and no number (Ben, 2026-12-01, 6b).
        case round

        /// Its work is a time: a set time, or held to failure.
        public var isTimed: Bool {
            switch self {
            case .seconds, .toFailure: true
            case .reps, .meters, .round: false
            }
        }
    }

    public let sets: Int
    public let amount: Amount

    public init(sets: Int, _ amount: Amount) {
        self.sets = sets
        self.amount = amount
    }
}
