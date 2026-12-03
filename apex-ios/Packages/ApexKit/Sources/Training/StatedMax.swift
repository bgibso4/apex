import Foundation

/// An est. 1RM Ben stated (Exercise detail's Set est. 1RM, or Start for a main lift with none), with when he last
/// stated it. It is his until he next logs the lift; then his sets' est. 1RM takes over (exercise-decisions turn
/// 54, e2a's line and e3c).
public struct StatedMax: Equatable, Sendable {
    public let pounds: Double
    public let stated: Date

    public init(pounds: Double, stated: Date) {
        self.pounds = pounds
        self.stated = stated
    }

    /// Whether it is still his among `sets`: no set of `liftID` was ticked after it was stated (a set never ticked
    /// has no moment, so it does not count).
    public func isInUse(of liftID: Exercise.ID, after sets: some Sequence<LoggedSet>) -> Bool {
        !sets.contains { $0.exerciseID == liftID && ($0.loggedAt ?? .distantPast) > stated }
    }
}
