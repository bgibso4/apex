import Core

/// A session of a program on the day a run puts it.
public struct ScheduledSession: Equatable, Sendable {
    public let session: Program.Session
    /// Nil while the run is paused and the session is not behind the pause: it is dated when the run is resumed.
    public let day: Day?
}
