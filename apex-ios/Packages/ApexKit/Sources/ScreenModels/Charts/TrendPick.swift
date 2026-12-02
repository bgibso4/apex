/// What a press on the est. 1RM graph picked, by the sessions' places in `TrendSeries.sessions`: one session, or a
/// group of PRs it snapped to (exercise-detail-notes, "Main-lift graph").
public nonisolated enum TrendPick: Equatable, Sendable {
    case session(Int)
    /// One PR, or PRs whose dots merged, the oldest first.
    case records([Int])
}
