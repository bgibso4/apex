import Core
import Training

/// A program as its card in Programs shows it. Design: APEX README, "Lists, search, filters" › Programs.
public nonisolated struct ProgramCard: Equatable, Identifiable, Sendable {
    public struct Block: Equatable, Sendable {
        public let name: String
        public let bars: [WeekBar]
    }

    public let id: Program.ID
    /// Goal and level: "Strength · Intermediate".
    public let eyebrow: String
    public let name: String
    public let line: String
    /// True for the program the app is on.
    public let isActive: Bool
    /// "Week 3 of 11", on the active program while one of its weeks is running.
    public let tag: String?
    public let blocks: [Block]
    public let stats: [Stat]

    /// The card of `program`. With `run`, a run of it, the card shows how far that run is on `today`.
    init(_ program: Program, run: ProgramRun? = nil, today: Day) {
        let week = run?.week(on: today, of: program)
        id = program.id
        isActive = run != nil
        eyebrow = "\(program.goal) · \(program.level)"
        name = program.name
        line = program.line
        tag = week.map { "Week \($0) of \(program.weekCount)" }
        stats = [
            Stat(value: String(program.weekCount), label: "Weeks"),
            Stat(value: String(program.daysAWeek), label: "Days a week"),
        ]

        // Outside the run's weeks nothing is current: before its first day no week is done, after its last all are.
        let weeksDone = run.map { run in week.map { $0 - 1 } ?? (today < run.startedOn ? 0 : program.weekCount) }
        blocks = Block.all(of: program, done: weeksDone, current: week)
    }
}

nonisolated extension ProgramCard.Block {
    /// A bar per week of `program`, in its blocks. `done` is how many weeks of a run are behind it and `current`
    /// the week it is in; with no run, `done` is nil and every bar is plain.
    static func all(of program: Program, done: Int?, current: Int?) -> [Self] {
        var number = 0
        return program.blocks.map { block in
            Self(
                name: block.name,
                bars: block.weeks.map { week in
                    number += 1
                    return WeekBar(
                        week: number, isDeload: week.isDeload, fill: fill(ofWeek: number, done: done, current: current))
                }
            )
        }
    }

    private static func fill(ofWeek number: Int, done: Int?, current: Int?) -> WeekBar.Fill {
        guard let done else { return .plain }
        if number == current { return .current }
        return number <= done ? .done : .upcoming
    }
}
