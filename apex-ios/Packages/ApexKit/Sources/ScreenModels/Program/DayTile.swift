import Core
import Training

/// One day of the week on a program's top card: its letter, lit when the program trains that day.
public nonisolated struct DayTile: Equatable, Sendable {
    public let letter: String
    public let isTrainingDay: Bool

    /// The seven tiles of `program`'s week, from the day its week opens on. With `run`, a run of it, the week is
    /// the run's: from the day chosen for it to open on, once one is, with each session on the day that puts it.
    static func week(of program: Program, run: ProgramRun? = nil) -> [Self] {
        guard let run else {
            let trainingDays = program.trainingDays
            return program.weekStart.week.map { Self(letter: $0.letter, isTrainingDay: trainingDays.contains($0)) }
        }
        return run.week(of: program).map { Self(letter: $0.weekday.letter, isTrainingDay: !$0.sessions.isEmpty) }
    }
}
