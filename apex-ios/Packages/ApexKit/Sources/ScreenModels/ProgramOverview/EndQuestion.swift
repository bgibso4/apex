/// What End program asks before it ends the run the app is on. The screen shows it as the system's confirmation
/// dialog. Design: APEX README, Program actions; overview-decisions, turns 14 and 15 (17c: "End program?", a red
/// "End Program", no program name).
public nonisolated struct EndQuestion: Equatable, Sendable {
    public let title = "End program?"
    /// "You’re in week 3 of 11. Your workouts stay in History."
    public let message: String
    /// The button that goes ahead.
    public let confirm = "End Program"

    /// Asks about the run as it stands. Outside its weeks (before its first day, past its last week) there is no
    /// week to name, and the message is its second sentence alone: neither state is designed.
    package init(_ progress: RunProgress) {
        let stays = "Your workouts stay in History."
        message = progress.week.map { "You’re in week \($0) of \(progress.program.weekCount). \(stays)" } ?? stays
    }
}
