import Foundation

/// A timed set running: which set of which exercise, and the moment ▶ started it. One a workout at most; it is
/// stored, so a kill finds it still running, or run out at the right moment (decision 4B: "The time should be up to
/// date and everything").
public struct WorkoutTimer: Equatable, Sendable {
    public let exerciseID: Exercise.ID
    public let number: Int
    public let startedAt: Date

    public init(exerciseID: Exercise.ID, number: Int, startedAt: Date) {
        self.exerciseID = exerciseID
        self.number = number
        self.startedAt = startedAt
    }
}
