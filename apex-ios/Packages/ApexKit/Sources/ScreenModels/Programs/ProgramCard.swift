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
    /// What the program is for. Nil on a past run's card, which has none (h-b-list).
    public let line: String?
    /// The program's focus, a tag per area ("Hips", "Core", "Back"); empty when it states none, and on a past run's
    /// card, which draws none (h-b-list).
    public let focus: [String]
    /// True for the program the app is on.
    public let isActive: Bool
    /// "Week 3 of 11", on the active program while one of its weeks is running; "Paused · Week 3 of 11" while that
    /// run is paused (APEX README, Program actions: "the program card reads “Paused · Week 3 of 11”").
    public let tag: String?
    /// The tag in grey: what happened to the run, not where it stands ("Ended early", as History's "Moved").
    public let isTagQuiet: Bool
    public let blocks: [Block]
    public let stats: [Stat]

    /// The card of `program`. With `run`, a run of it, the card shows how far that run is on `today`.
    init(_ program: Program, run: ProgramRun? = nil, today: Day) {
        let progress = run.map { RunProgress(run: $0, of: program, on: today) }
        self.init(
            program,
            isActive: run != nil,
            tag: progress.flatMap(Self.tag),
            blocks: Block.all(of: program, progress: progress)
        )
    }

    /// Home's card of the run the app is on: its tag as Programs' active card says it, and each week's column
    /// filled by the share of its sessions done, the week under way in the accent (grey while paused), the rest
    /// in moss (home-decisions 24a, Locked in turn 26).
    init(logging progress: RunProgress) {
        self.init(
            progress.program,
            isActive: true,
            tag: Self.tag(of: progress),
            blocks: Block.all(of: progress.program) {
                .logged(share: progress.share(ofWeek: $0), ink: progress.ink(ofWeek: $0))
            }
        )
    }

    /// The card of a run of `progress`'s program that has ended: each week's column filled in moss by the share of
    /// its sessions done, by the same rule (Home's card for the program that ended, the Home demo's `psEnded`, and
    /// the celebration card's bar).
    init(ended progress: RunProgress) {
        self.init(
            progress.program,
            isActive: false,
            tag: nil,
            blocks: Block.all(of: progress.program) { .logged(share: progress.share(ofWeek: $0), ink: .earned) }
        )
    }

    /// "Week 3 of 11", or "Paused · Week 3 of 11" while the run is paused. Nil outside the run's weeks.
    private static func tag(of progress: RunProgress) -> String? {
        let week = progress.weekOfProgram
        return progress.pausedSince == nil ? week : ["Paused", week].compactMap(\.self).joined(separator: " · ")
    }

    /// A run that has ended, on Past programs (h-b-list): its dates as the eyebrow, "Ended early" in grey on one
    /// that stopped short, no line, each week's column filled in moss by its share done (`init(ended:)`), and its
    /// own `stats`.
    init(past progress: RunProgress, dates: String, endedEarly: Bool, stats: [Stat]) {
        let ended = Self(ended: progress)
        id = ended.id
        isActive = false
        eyebrow = dates
        name = ended.name
        line = nil
        focus = []
        tag = endedEarly ? "Ended early" : nil
        isTagQuiet = true
        blocks = ended.blocks
        self.stats = stats
    }

    private init(_ program: Program, isActive: Bool, tag: String?, blocks: [Block]) {
        id = program.id
        self.isActive = isActive
        eyebrow = "\(program.goal) · \(program.level)"
        name = program.name
        line = program.line
        focus = program.focusTags
        self.tag = tag
        isTagQuiet = false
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
