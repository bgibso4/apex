/// What Pause program asks before it pauses the run the app is on. The screen shows it as the system's
/// confirmation dialog. Design: APEX README, Program actions ("Apple’s confirmation dialog, “Pause program?”, one
/// button “Pause Program”; paused until you resume"); overview-decisions, turn 16 (20b). The README gives the
/// dialog no message, so it has none.
public nonisolated struct PauseQuestion: Equatable, Sendable {
    public let title = "Pause program?"
    /// The button that goes ahead.
    public let confirm = "Pause Program"

    package init() {}
}
