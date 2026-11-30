import Core

/// One go at a program: which program, and the day its first week began.
public struct ProgramRun: Equatable, Sendable {
    private static let daysInAWeek = 7

    public let programID: Program.ID
    public let startedOn: Day

    public init(programID: Program.ID, startedOn: Day) {
        self.programID = programID
        self.startedOn = startedOn
    }

    /// The week of `program` that `day` falls in: 1 for the run's first seven days, and so on.
    /// Nil before the run's first day and after its last week.
    public func week(on day: Day, of program: Program) -> Int? {
        let daysIn = day.days(since: startedOn)
        guard daysIn >= 0 else { return nil }
        let week = daysIn / Self.daysInAWeek + 1
        return week <= program.weekCount ? week : nil
    }

    /// The day week `number` of the run opens on: the run's first day for week 1, seven days on for each after.
    public func firstDay(ofWeek number: Int) -> Day {
        startedOn.adding(days: (number - 1) * Self.daysInAWeek)
    }

    /// The last day of week `number`: the day before the next week opens.
    public func lastDay(ofWeek number: Int) -> Day {
        firstDay(ofWeek: number + 1).adding(days: -1)
    }

    /// The last day of the run's last week.
    public func lastDay(of program: Program) -> Day {
        lastDay(ofWeek: program.weekCount)
    }

    /// The sessions of week `number`, each on its own weekday inside that week's seven days, in date order. Two on
    /// one day keep the order the program writes them in.
    public func sessions(inWeek number: Int, of program: Program) -> [ScheduledSession] {
        let days = (0..<Self.daysInAWeek).map(firstDay(ofWeek: number).adding(days:))
        return days.flatMap { day in
            program.sessions(on: day.weekday).map { ScheduledSession(session: $0, day: day) }
        }
    }
}
