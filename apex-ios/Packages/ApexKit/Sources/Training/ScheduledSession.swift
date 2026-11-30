import Core

/// A session of a program on the day a run puts it.
public struct ScheduledSession: Equatable, Sendable {
    public let session: Program.Session
    public let day: Day
}
