/// Where the workout in progress is shown outside the app: the lock-screen card, and the banner when a rest ends
/// (issue 153). The app's own seam in front of the system's frameworks: `WorkoutModel` tells it what the workout
/// looks like after every read, and that it is over when none runs, and never names a framework (AGENTS.md, "Hard
/// rules", the gateway rule). A plug ignores a glance it already shows.
public protocol WorkoutPresence {
    /// The workout in progress, as it is now.
    func show(_ glance: WorkoutGlance)
    /// No workout is in progress: finished, discarded, its run ended, or none was.
    func end()
}

/// No plug: designed states, pictures and the Mac tests that are not about the card.
public struct NoPresence: WorkoutPresence {
    public init() {}
    public func show(_ glance: WorkoutGlance) {}
    public func end() {}
}

extension WorkoutPresence where Self == NoPresence {
    /// No plug.
    public static var none: NoPresence { NoPresence() }
}
