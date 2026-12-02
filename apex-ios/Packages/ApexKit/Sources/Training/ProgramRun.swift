import Core

/// One go at a program: which program, the day its first week began, the times it was paused and the times the day
/// its week opens on was chosen. The one place a run's dates are worked out: when each week opens, the day each
/// session falls on, and the run's last day.
public struct ProgramRun: Equatable, Sendable {
    public let programID: Program.ID
    public let startedOn: Day
    /// The times the run was paused, in the order they began. One at most has not been resumed.
    public let pauses: [ProgramPause]
    /// The times the day the run's week opens on was chosen, in the order they were.
    public let weekStarts: [ProgramWeekStart]
    /// The sessions its finished workouts did. A pause never moves a session done by the day it began.
    public let done: [DoneSession]

    public init(
        programID: Program.ID,
        startedOn: Day,
        pauses: [ProgramPause] = [],
        weekStarts: [ProgramWeekStart] = [],
        done: [DoneSession] = []
    ) {
        self.programID = programID
        self.startedOn = startedOn
        self.pauses = pauses
        self.weekStarts = weekStarts
        self.done = done
    }

    /// The pause the run is in. Nil when it is not paused.
    public var openPause: ProgramPause? { pauses.first { $0.resumedOn == nil } }

    /// The day of the week the run's weeks open on from here on: the one chosen last and, until one is chosen, the
    /// weekday of the run's first day.
    public var weekOpens: Weekday { weekStarts.last?.weekday ?? startedOn.weekday }

    /// The run as it would be with `weekday` chosen on `day` as the day its week opens on: what a screen shows
    /// before the choice is saved. Dated as storage dates it (`ProgramsStorage.chooseWeekStart`): no earlier than
    /// the run's first day, its last choice and its last resume.
    public func choosing(_ weekday: Weekday, on day: Day) -> Self {
        let earliest = [startedOn] + weekStarts.suffix(1).map(\.chosenOn) + pauses.compactMap(\.resumedOn)
        let chosenOn = earliest.reduce(day, max)
        return Self(
            programID: programID,
            startedOn: startedOn,
            pauses: pauses,
            weekStarts: weekStarts + [ProgramWeekStart(weekday: weekday, chosenOn: chosenOn)],
            done: done
        )
    }

    /// The seven days of the run's week as last chosen, each with its sessions, for a screen to list. They start
    /// on the day chosen. Until one is chosen they start on the day the program's week opens on, wherever in that
    /// week the run began: issue 113 asks where such a run's weeks begin, and is open.
    public func week(of program: Program) -> [ScheduledWeekday] {
        let opens = weekOpens
        let places = sessionsByPlace(of: program)
        let first = weekStarts.isEmpty ? program.weekStart : opens
        return first.week.map { ScheduledWeekday(weekday: $0, sessions: places[opens.days(until: $0)]) }
    }

    /// Whether `other` is this run as another read found it. A run is told by its program and its first day: its
    /// pauses and the day its week opens on change while a screen shows it.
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

    /// Every session of the run, week after week in the order they are trained, each with its day, or none while a
    /// pause leaves it undated. A screen that shows days reads the same sessions week by week, to know each one's
    /// week (`sessions(inWeek:of:)`, through `RunProgress.planned`): a
    /// day is a training day when one of these is dated on it, whatever the program's own weekdays say.
    public func sessions(of program: Program) -> [ScheduledSession] {
        weeks(of: program).flatMap(\.sessions)
    }

    /// The session a paused run picks up at: the first one a pause leaves undated. Nil when the run is not paused,
    /// and when no session is left.
    public func leftOff(of program: Program) -> Program.Session? {
        sessions(of: program).first { $0.day == nil }?.session
    }
}
