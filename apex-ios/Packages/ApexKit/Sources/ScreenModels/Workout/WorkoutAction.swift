/// What the button of the Workout tab's one card does, when the tab shows a card and no day.
public nonisolated enum WorkoutAction: Equatable, Sendable {
    /// "Choose a program" and "Choose next program": opens Programs, which is pushed over Home.
    case choosePrograms
    /// "Resume program": resumes the run, as Home's paused card does.
    case resume
}
