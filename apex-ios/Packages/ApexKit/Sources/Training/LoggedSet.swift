import Foundation

/// A set of a workout as stored: its exercise and number, the numbers it holds, and, once ticked, the moment it
/// was logged. Its numbers stay when it is un-logged (workout-notes: "The numbers stay in the row").
public struct LoggedSet: Equatable, Sendable {
    public let exerciseID: Exercise.ID
    /// From 1. A superset's member's number is its round.
    public let number: Int
    public let values: SetValues
    /// When it was ticked. Nil while it is not.
    public let loggedAt: Date?
    /// Its rest was skipped (a tap on the countdown).
    public let restSkipped: Bool

    public init(exerciseID: Exercise.ID, number: Int, values: SetValues, loggedAt: Date?, restSkipped: Bool = false) {
        self.exerciseID = exerciseID
        self.number = number
        self.values = values
        self.loggedAt = loggedAt
        self.restSkipped = restSkipped
    }

    public var isLogged: Bool { loggedAt != nil }
}
