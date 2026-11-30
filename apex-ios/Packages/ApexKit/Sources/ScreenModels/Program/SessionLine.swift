import Training

/// One session in a list of a week's sessions: its day, its name, and what stands at its right.
/// Design: APEX README, Program overview ("a row per session: day and date, name, length or ✓ or Today").
public nonisolated struct SessionLine: Equatable, Sendable {
    /// "Mon" for a program with no run; "Mon 17" in a run; "—" while a pause leaves the session undated.
    public let day: String
    public let name: String
    /// "Today", on the day itself. A session's length and its ✓ come with the data they need: a program states
    /// no length, and nothing records a session as done yet.
    public let note: String?
    /// Its day is behind: the name is drawn grey.
    public let isPast: Bool

    package init(day: String, name: String, note: String?, isPast: Bool) {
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
        progress.run.sessions(inWeek: number, of: progress.program).map { scheduled in
            guard let day = scheduled.day else {
                return Self(day: RunProgress.undated, name: scheduled.session.name, note: nil, isPast: false)
            }
            return Self(
                day: day.weekdayAndDay,
                name: scheduled.session.name,
                note: day == progress.today ? "Today" : nil,
                isPast: day < progress.today
            )
        }
    }

    /// The sessions of any week of a program with no run, from the day its week opens on, as the day tiles are
    /// drawn.
    static func week(of program: Program) -> [Self] {
        program.weekStart.week.flatMap { day in
            program.sessions(on: day).map { Self(day: day.short, name: $0.name, note: nil, isPast: false) }
        }
    }
}
