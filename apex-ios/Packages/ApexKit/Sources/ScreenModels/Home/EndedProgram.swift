import Core
import OSLog
import Training

/// A run that has ended, of a program this build has: what Home shows when no program is active (the run that ended
/// last), and each of Past programs' runs.
nonisolated struct EndedProgram: Equatable, Sendable {
    /// The run on today, with its finished workouts.
    let progress: RunProgress
    /// The run's last day.
    let endedOn: Day

    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// The line above the "No Active Program" card (home-decisions 13d): "Pillars ended Aug 20".
    var line: String { "\(progress.program.name) ended \(endedOn.monthAndDay)" }

    /// `ended`, its program one of `programs`, on `today`. Nil for a program this build does not have, logged:
    /// nothing of it is shown. Not a failure, as it is for the run the app is on: Ben is no longer on that program,
    /// and what it ran is all that is lost.
    init?(_ ended: EndedRun, of programs: [Program], on today: Day) {
        guard let program = programs.first(where: { $0.id == ended.programID }) else {
            Self.logger.error(
                "An ended run is of a program this build lacks: \(ended.programID, privacy: .public)")
            return nil
        }
        progress = RunProgress(run: ended.run, of: program, on: today, workouts: ended.workouts)
        endedOn = ended.endedOn
    }
}
