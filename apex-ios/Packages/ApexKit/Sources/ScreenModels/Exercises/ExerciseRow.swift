import Training

/// A row of All exercises (exercises-decisions r2a): the name, the last day it was logged under it, its best at the
/// right (plan 2026-12-02-all-exercises, rule 3).
public struct ExerciseRow: Identifiable, Hashable, Sendable {
    public let id: Exercise.ID
    public let name: String
    /// "Today", "Mon", "Oct 29", or "Not logged yet".
    public let line: String
    /// "368" and "lb", "15" and "reps", "0:45" and no unit; nil when never logged.
    public let best: Best?

    public struct Best: Hashable, Sendable {
        public let value: String
        public let unit: String?

        public init(value: String, unit: String?) {
            self.value = value
            self.unit = unit
        }
    }
}

/// The rows under one letter (r1b): `#` for names that start with no letter.
public struct ExerciseSection: Identifiable, Hashable, Sendable {
    public let letter: String
    public let rows: [ExerciseRow]
    public var id: String { letter }
}
