import Core

/// A time a run was paused: the day Ben paused it and, once he has, the day he resumed. What he did, never what
/// follows from it: where the run's sessions land afterwards is worked out from these two days (`ProgramRun`).
public struct ProgramPause: Equatable, Sendable {
    public let pausedOn: Day
    /// Nil while the run is still paused.
    public let resumedOn: Day?

    public init(pausedOn: Day, resumedOn: Day? = nil) {
        self.pausedOn = pausedOn
        self.resumedOn = resumedOn
    }
}
