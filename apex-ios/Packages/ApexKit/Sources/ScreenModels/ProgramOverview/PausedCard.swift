/// The card the overview opens with while its run is paused: since when, what comes next, and the way back.
/// Design: APEX README, Program actions ("a paused card (“Paused”, “Since Thu, Aug 20”, “Next: <session>”, Resume
/// program as the main blue button)"); overview-decisions, turns 18 and 19 (21d, 21f).
public nonisolated struct PausedCard: Equatable, Sendable {
    public let eyebrow = "Paused"
    /// "Since Thu, Aug 20": the day the run was paused.
    public let title: String
    /// "Next: Upper Strength · Heavy Pull": the session the run picks up at. Nil when none is left.
    public let line: String?
    /// The card's button.
    public let resume = "Resume program"

    /// Nil for a run that is not paused.
    package init?(_ progress: RunProgress) {
        guard let since = progress.pausedSince else { return nil }
        title = "Since \(since.weekdayMonthAndDay)"
        line = progress.run.leftOff(of: progress.program).map { "Next: \($0.name)" }
    }
}
