import Training

/// One session in a list of a week's sessions: its day, its name, and what stands at its right.
/// Design: APEX README, Program overview ("a row per session: day and date, name, length or ✓ or Today").
public nonisolated struct SessionLine: Equatable, Identifiable, Sendable {
    /// Which session of its program a line is: the week, from 1, and its place among that week's sessions in the
    /// order they are trained, from 0.
    public struct Place: Hashable, Sendable {
        public let week: Int
        public let index: Int

        package init(week: Int, index: Int) {
            self.week = week
            self.index = index
        }
    }

    public let id: Place
    /// "Mon" for a program with no run; "Mon 17" in a run; "—" while a pause leaves the session undated.
    public let day: String
    public let name: String
    /// "Today", on the day itself. A session's length and its ✓ come with the data they need: a program states
    /// no length, and nothing records a session as done yet.
    public let note: String?
    /// Its day is behind: the name is drawn grey.
    public let isPast: Bool

    package init(id: Place, day: String, name: String, note: String?, isPast: Bool) {
        self.id = id
        self.day = day
        self.name = name
        self.note = note
        self.isPast = isPast
    }
}

nonisolated extension SessionLine {
    /// The sessions of week `number` of the run, each on its day. One a pause leaves undated has no day to be
    /// behind or to be today: nothing is due while paused.
    static func week(_ number: Int, of progress: RunProgress) -> [Self] {
        progress.run.sessions(inWeek: number, of: progress.program).enumerated().map { index, scheduled in
            let id = Place(week: number, index: index)
            guard let day = scheduled.day else {
                return Self(id: id, day: RunProgress.undated, name: scheduled.session.name, note: nil, isPast: false)
            }
            return Self(
                id: id,
                day: day.weekdayAndDay,
                name: scheduled.session.name,
                note: day == progress.today ? "Today" : nil,
                isPast: day < progress.today
            )
        }
    }

    /// The sessions of week `number` of a program with no run, from the day its week opens on, as the day tiles
    /// are drawn.
    static func week(_ number: Int, of program: Program) -> [Self] {
        program.sessionsInOrder.enumerated().map { index, session in
            Self(
                id: Place(week: number, index: index),
                day: session.weekday.short,
                name: session.name,
                note: nil,
                isPast: false
            )
        }
    }
}

nonisolated extension Program {
    /// The week's sessions in the order they are trained with no run: from the day the program's week opens on.
    var sessionsInOrder: [Session] {
        weekStart.week.flatMap { sessions(on: $0) }
    }
}
