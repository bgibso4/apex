import Core
import Training

/// A program as its card in Programs shows it. Design: APEX README, "Lists, search, filters" › Programs.
public nonisolated struct ProgramCard: Equatable, Identifiable, Sendable {
    public struct Block: Equatable, Sendable {
        /// The block's name in every form it can be drawn in under its weeks, in the order they are preferred: in
        /// full, then the short form its program states, when it states one ("Hypertrophy", "Hyp").
        public let names: [String]
        public let bars: [WeekBar]
    }

    public let id: Program.ID
    /// Goal and level: "Strength · Intermediate".
    public let eyebrow: String
    public let name: String
    public let line: String
    /// True for the program the app is on.
    public let isActive: Bool
    /// "Week 3 of 11", on the active program while one of its weeks is running; "Paused · Week 3 of 11" while that
    /// run is paused (APEX README, Program actions: "the program card reads “Paused · Week 3 of 11”").
    public let tag: String?
    public let blocks: [Block]
    public let stats: [Stat]

    /// The card of `program`. With `run`, a run of it, the card shows how far that run is on `today`.
    init(_ program: Program, run: ProgramRun? = nil, today: Day) {
        let progress = run.map { RunProgress(run: $0, of: program, on: today) }
        id = program.id
        isActive = run != nil
        eyebrow = "\(program.goal) · \(program.level)"
        name = program.name
        line = program.line
        let week = progress?.weekOfProgram
        tag = progress?.pausedSince == nil ? week : ["Paused", week].compactMap(\.self).joined(separator: " · ")
        stats = [
            Stat(value: String(program.weekCount), label: "Weeks"),
            Stat(value: String(program.daysAWeek), label: "Days a week"),
        ]
        blocks = Block.all(of: program, progress: progress)
    }
}

nonisolated extension ProgramCard.Block {
    /// A bar per week of `program`, in its blocks. With `progress`, a run of it, each bar says how its week
    /// stands, and the week a paused run stands in is not the current one but the paused one; with none every bar
    /// is plain.
    static func all(of program: Program, progress: RunProgress?) -> [Self] {
        var number = 0
        let fill = { (week: Int) -> WeekBar.Fill in
            guard let progress else { return .plain }
            let fill = progress.fill(ofWeek: week)
            return fill == .current && progress.pausedSince != nil ? .paused : fill
        }
        return program.blocks.map { block in
            Self(
                names: [block.name, block.shortName].compactMap(\.self),
                bars: block.weeks.map { week in
                    number += 1
                    return WeekBar(week: number, isDeload: week.isDeload, fill: fill(number))
                }
            )
        }
    }
}
