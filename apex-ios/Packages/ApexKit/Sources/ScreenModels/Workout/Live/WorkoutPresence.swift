import Foundation

/// Where a workout in progress shows outside the app: the lock-screen card (a Live Activity) once Ben has chosen
/// its layout (decisions spec, 1a and 1c). The workout's model tells it what the workout looks like after every
/// change and that it is over; what draws it plugs in behind this, in its own place, and nothing else of the app
/// names the framework. Until then nothing is plugged in (`NoPresence`).
public protocol WorkoutPresence {
    func show(_ glance: WorkoutGlance)
    func end()
}

/// What a glance at the locked phone shows of the workout: what is known the moment a set is logged.
public nonisolated struct WorkoutGlance: Equatable, Sendable {
    /// "Upper Strength · Heavy Pull".
    public let session: String
    /// The exercise on, and the next set of it: "Barbell Row · Set 3 of 4". Nil once every set is logged.
    public let next: String?
    /// When the rest running ends. Nil when none runs.
    public let restEndsAt: Date?
}

/// No lock-screen card: what the app plugs in until one is built.
public struct NoPresence: WorkoutPresence {
    public init() {}
    public func show(_ glance: WorkoutGlance) {}
    public func end() {}
}
