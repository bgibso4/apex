import Core

/// The run that ended last, of a program this build has: what Home shows when no program is active.
nonisolated struct EndedProgram: Equatable, Sendable {
    /// The run on today, with its finished workouts.
    let progress: RunProgress
    /// The run's last day.
    let endedOn: Day

    /// The line above the "No Active Program" card (home-decisions 13d): "Pillars ended Aug 20".
    var line: String { "\(progress.program.name) ended \(endedOn.monthAndDay)" }
}
