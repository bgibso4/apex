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

    public let name: String
    /// The lift, whose Exercise detail the row opens.
    public let exercise: Exercise
    public let start: String
    public let end: String
    public let change: Change

    public var id: String { name }

    package init(exercise: Exercise, start: String, end: String, change: Change) {
        self.exercise = exercise
        name = exercise.name
        self.start = start
        self.end = end
        self.change = change
    }
}
