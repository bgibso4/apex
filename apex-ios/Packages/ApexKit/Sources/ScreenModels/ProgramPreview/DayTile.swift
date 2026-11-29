import Core
import Training

/// One day of the week on a program's top card: its letter, lit when the program trains that day.
public nonisolated struct DayTile: Equatable, Sendable {
    public let letter: String
    public let isTrainingDay: Bool

    /// The seven tiles of `program`'s week, from the day its week opens on.
    static func week(of program: Program) -> [Self] {
        let trainingDays = program.trainingDays
        return program.weekStart.week.map { Self(letter: $0.letter, isTrainingDay: trainingDays.contains($0)) }
    }
}
