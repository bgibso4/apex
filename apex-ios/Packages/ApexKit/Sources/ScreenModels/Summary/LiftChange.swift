import Training

/// A main lift from the first workout that trained it in the run to the last (turn 4): "245 → 295", "+50".
public nonisolated struct LiftChange: Equatable, Sendable, Identifiable {
    public enum Change: Equatable, Sendable {
        /// Heavier: "+50", in moss.
        case gain(String)
        /// Lighter: "−5", in grey.
        case loss(String)
        /// "Same".
        case same
    }

    /// The lift, whose Exercise detail the row opens.
    public let exercise: Exercise
    public let start: String
    public let end: String
    public let change: Change
    /// The heaviest set of the first workout, then of the last, in pounds: what the Program review words through
    /// `Measures`.
    public let startPounds: Double
    public let endPounds: Double

    public var name: String { exercise.name }
    public var id: String { name }

    package init(
        exercise: Exercise, start: String, end: String, change: Change, startPounds: Double, endPounds: Double
    ) {
        self.exercise = exercise
        self.start = start
        self.end = end
        self.change = change
        self.startPounds = startPounds
        self.endPounds = endPounds
    }
}
