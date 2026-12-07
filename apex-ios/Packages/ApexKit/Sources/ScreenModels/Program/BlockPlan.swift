import Training

/// A block's sheet: The plan. Design: APEX README, Program overview ("The plan (weeks, main-lift
/// scheme, RPE cap, accessories, deload)") and Program preview ("a block opens The plan, no So far").
public nonisolated struct BlockPlan: Equatable, Identifiable, Sendable {
    /// The block's place in the program, from 0.
    public let id: Int
    public let title: String
    /// "Block 1 of 4".
    public let line: String
    /// At the right of The plan, in a run: where the block stands, "Starts Sep 7". Nil with no run, while a pause
    /// leaves the block's days undated, and for the block the run is in, whose So far says it instead (the demo).
    public let note: String?
    /// So far, above The plan, for the block the run is in. Nil for any other, and when the history it is made from
    /// was not given.
    public let soFar: BlockSoFar?
    /// The plan, a row per fact.
    public let rows: [Stat]

    /// Nil when the program has no block at `index`. `progress` is a run of the program: the block then says
    /// where it stands, and its weeks their dates ("6–9 · Sep 7 – Oct 4"), unless a pause leaves them undated.
    /// `entries`, the app's finished workouts as History knows them, give the block the run is in its So far.
    package init?(
        ofBlock index: Int, in program: Program, progress: RunProgress? = nil, entries: [HistoryEntry]? = nil
    ) {
        guard program.blocks.indices.contains(index) else { return nil }
        let block = program.blocks[index]
        let weeks = program.weeks(ofBlock: index)
        let deload = zip(weeks, block.weeks).first { $0.1.isDeload }?.0
        let dates = progress.flatMap { $0.days(ofBlock: index) }.map { days in
            " · \(days.lowerBound.monthAndDay) – \(days.upperBound.monthAndDay)"
        }
        id = index
        title = block.name
        line = "Block \(index + 1) of \(program.blocks.count)"
        soFar = progress.flatMap { progress in
            entries.flatMap { BlockSoFar(ofBlock: index, progress: progress, entries: $0) }
        }
        note = soFar == nil ? progress.flatMap { $0.line(ofBlock: index) } : nil
        rows = [
            Stat(value: WeeksBlock.range(weeks) + (dates ?? ""), label: "Weeks"),
            Stat(value: Self.mainLifts(ofBlock: index, in: program), label: "Main lifts"),
            Stat(value: block.rpeCap.map(String.init) ?? ProgressionText.none, label: "RPE cap"),
            Stat(
                value: block.accessories.map { "\($0), \(ProgressionText.stepUp)" } ?? ProgressionText.none,
                label: "Accessories"
            ),
            // Deloads never step up (overview-decisions, turn 2).
            Stat(value: deload.map { "Week \($0), no step-ups" } ?? ProgressionText.none, label: "Deload"),
        ]
    }

    /// What the block's main lifts share: their whole scheme where every lift has the same ("5×5 · 70 → 75%"),
    /// their sets and reps where only the percentages differ ("4×8"), and otherwise that they differ.
    private static func mainLifts(ofBlock index: Int, in program: Program) -> String {
        let lifts = program.mainLifts.map { (lift: $0.lift, weeks: program.weeks(of: $0, inBlock: index)) }
        guard !lifts.isEmpty else { return ProgressionText.none }
        let wordings: [(Exercise, [ProgressionText.Week]) -> String] = [
            { ProgressionText.span(of: $1, max: nil, lift: $0, measures: .standard) },
            { ProgressionText.schemes(of: $1) },
        ]
        for wording in wordings {
            let said = Set(lifts.map { wording($0.lift, $0.weeks) })
            if said.count == 1, let one = said.first { return one }
        }
        return "By lift"
    }
}
