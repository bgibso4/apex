/// A lift whose progression is written into a program: its work in every week, as a share of the lift's est. 1RM.
/// An accessory has none: it steps up when it feels easy (overview-decisions, turn 2).
public struct MainLift: Equatable, Sendable {
    /// What one week asks of the lift.
    public enum Work: Equatable, Sendable {
        /// Sets of reps at a percentage of the lift's est. 1RM: `72.5` is 72.5%.
        case sets(Int, reps: Int, percent: Double)
        /// A heavy single, worked up to. The week tests the lift, so it plans no weight.
        case test
    }

    public let lift: Exercise
    /// The lift's work in each week of the program, the first week first.
    public let weeks: [Work]

    public init(_ lift: Exercise, weeks: [Work]) {
        self.lift = lift
        self.weeks = weeks
    }
}
