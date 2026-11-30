import Core

/// One go at a program: which program, the day its first week began, and the times it was paused. The one place a
/// run's dates are worked out: when each week opens, the day each session falls on, and the run's last day.
public struct ProgramRun: Equatable, Sendable {
    public let programID: Program.ID
    public let startedOn: Day
    /// The times the run was paused, in the order they began. One at most has not been resumed.
    public let pauses: [ProgramPause]

    public init(programID: Program.ID, startedOn: Day, pauses: [ProgramPause] = []) {
        self.programID = programID
        self.startedOn = startedOn
        self.pauses = pauses
    }

    /// The pause the run is in. Nil when it is not paused.
    public var openPause: ProgramPause? { pauses.first { $0.resumedOn == nil } }

    /// Whether `other` is this run as another read found it. A run is told by its program and its first day: its
    /// pauses change while a screen shows it.
    public func isSameRun(as other: Self) -> Bool {
        programID == other.programID && startedOn == other.startedOn
    }

    /// The week of `program` that `day` falls in: 1 from the day the run started until week 2 opens, and so on.
    /// Nil before the run's first day and after its last week. While the run is paused nothing progresses: no week
    /// past the pause has a day to open on, so every later day is in the week the pause began in.
    public func week(on day: Day, of program: Program) -> Int? {
        // The last entry is the week that would follow the run's last: a day in it is past the run.
        let index = weeks(of: program).lastIndex { week in week.firstDay.map { $0 <= day } ?? false }
        return index.flatMap { $0 < program.weekCount ? $0 + 1 : nil }
    }

    /// The day week `number` opens on. Nil for a week a pause leaves undated: one that had not opened when a run
    /// still paused was paused. Nil too for a number that is no week's, bar the one after the last.
    public func firstDay(ofWeek number: Int, of program: Program) -> Day? {
        let weeks = weeks(of: program)
        return weeks.indices.contains(number - 1) ? weeks[number - 1].firstDay : nil
    }

    /// The last day of week `number`: the day before the next week opens. Nil while that is not dated.
    public func lastDay(ofWeek number: Int, of program: Program) -> Day? {
        firstDay(ofWeek: number + 1, of: program)?.adding(days: -1)
    }

    /// The last day of the run's last week. Nil while the run is paused before it.
    public func lastDay(of program: Program) -> Day? {
        lastDay(ofWeek: program.weekCount, of: program)
    }

    /// The sessions of week `number`, in the order they are trained. Each has its day, or none while a pause leaves
    /// it undated. Two on one day keep the order the program writes them in.
    public func sessions(inWeek number: Int, of program: Program) -> [ScheduledSession] {
        let weeks = weeks(of: program).dropLast()
        return weeks.indices.contains(number - 1) ? weeks[number - 1].sessions : []
    }

    /// The session a paused run picks up at: the first one a pause leaves undated. Nil when the run is not paused,
    /// and when no session is left.
    public func leftOff(of program: Program) -> Program.Session? {
        weeks(of: program).lazy.flatMap(\.sessions).first { $0.day == nil }?.session
    }
}
