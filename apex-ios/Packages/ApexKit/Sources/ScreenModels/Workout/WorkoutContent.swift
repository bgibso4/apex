/// What the Workout tab shows at rest: the line under its title and, under that, this week with the day picked on
/// its strip, or one card with one thing to do when no day is to be shown.
/// Design: workout-decisions, "Workout tab at rest: where it stands"; design/export/app/workout.dc.html.
public nonisolated struct WorkoutContent: Equatable, Sendable {
    public enum Body: Equatable, Sendable {
        /// A program is running: this week, and the day picked on its strip.
        case week(WorkoutWeek)
        /// No day to show. No program is active (Home's No Active Program card: workout-decisions turn 9g), the run
        /// is paused (nothing is due until it is resumed), or it is past its last week.
        case card(ActionCard, WorkoutAction)
    }

    /// "Pillars · Week 3 of 11 · Hypertrophy": where the run is, as under Home's wordmark. Nil with no program.
    public let subheader: String?
    public let body: Body

    package init(subheader: String?, body: Body) {
        self.subheader = subheader
        self.body = body
    }
}
