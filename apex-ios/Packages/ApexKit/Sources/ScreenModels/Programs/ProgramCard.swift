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
        let week = progress?.weekOfProgram
        self.init(
            program,
            isActive: run != nil,
            tag: progress?.pausedSince == nil ? week : ["Paused", week].compactMap(\.self).joined(separator: " · "),
            blocks: Block.all(of: program, progress: progress)
        )
    }

    /// The card of a run of `progress`'s program that ended on `last`: each week's bar filled by the share of its
    /// sessions done (Home's card for the program that ended, the Home demo's `psEnded`).
    init(ended progress: RunProgress, on last: Day) {
        let program = progress.program
        self.init(
            program,
            isActive: false,
            tag: nil,
            blocks: Block.all(of: program) { .logged(share: progress.share(ofWeek: $0, endingOn: last)) }
        )
    }

    private init(_ program: Program, isActive: Bool, tag: String?, blocks: [Block]) {
        id = program.id
        self.isActive = isActive
        eyebrow = "\(program.goal) · \(program.level)"
        name = program.name
        line = program.line
        self.tag = tag
        stats = [
            Stat(value: String(program.weekCount), label: "Weeks"),
            Stat(value: String(program.daysAWeek), label: "Days a week"),
        ]
        self.blocks = blocks
    }
}

nonisolated extension ProgramCard.Block {
    /// A bar per week of `program`, in its blocks. With `progress`, a run of it, each bar says how its week
    /// stands, and the week a paused run stands in is not the current one but the paused one; with none every bar
    /// is plain.
    static func all(of program: Program, progress: RunProgress?) -> [Self] {
        all(of: program) { week in
            guard let progress else { return .plain }
            let fill = progress.fill(ofWeek: week)
            return fill == .current && progress.pausedSince != nil ? .paused : fill
        }
    }

    /// A bar per week of `program`, in its blocks, each filled as `fill` says of its week's number.
    static func all(of program: Program, fill: (Int) -> WeekBar.Fill) -> [Self] {
        var number = 0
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
