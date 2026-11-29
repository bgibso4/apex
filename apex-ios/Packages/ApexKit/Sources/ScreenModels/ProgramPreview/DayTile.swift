import Core
import Training

/// One day of the week on a program's top card: its letter, lit when the program trains that day.
public nonisolated struct DayTile: Equatable, Sendable {
    public let letter: String
    public let isTrainingDay: Bool

    /// The seven tiles of `program`'s week, Monday first.
    static func week(of program: Program) -> [Self] {
        let trainingDays = program.trainingDays
        return Weekday.allCases.map { Self(letter: $0.letter, isTrainingDay: trainingDays.contains($0)) }
    }
}
