import Training

/// A program's Progression tab: every main lift's plan across the program, and the Accessories row. The Blocks
/// rows under them are the content model's `blockRows`. Design: APEX README, Program preview (overview-decisions,
/// 15a) and Program overview ("this week's sets × reps · weight, and a step line of the planned weight").
public nonisolated struct ProgramProgression: Equatable, Sendable {
    public struct LiftRow: Equatable, Identifiable, Sendable {
        public let id: Exercise.ID
        public let name: String
        /// "5×5 · 260 lb → 3×2 · 340 lb", or in percentages for a lift with no est. 1RM. In a week of a run, that
        /// week's work: "This week 4×7 · 260 lb".
        public let line: String
        /// The step line: one per week, how high the week's percentage sits between the lift's lowest (0) and
        /// highest (1). Nil for a week that plans no weight.
        public let steps: [Double?]
        /// The step of the week a run is in, from 0: where the line's dot sits. Nil with no run, and outside its
        /// weeks.
        public let currentStep: Int?
    }

    public struct AccessoriesRow: Equatable, Sendable {
        /// "8 accessories": as many as the sheet it opens lists.
        public let title: String
        /// "Base 3×10–12 · step up when easy": the first block's work, and the app's rule. In a week of a run
        /// the block is the one the run is in: "This block 3×10–12 · step up when easy".
        public let line: String
    }

    /// At the right of the Main lifts label: "From your est. 1RM", or "Planned weight" in a run (each its demo's).
    /// Nil when no lift reads in pounds.
    public let note: String?
    public let lifts: [LiftRow]
    /// Nil for a program with no accessories in the week its sheet shows.
    public let accessories: AccessoriesRow?

    /// `maxes` is the est. 1RM, in pounds, of every lift that has one, its weights shown in `measures`. With
    /// `progress`, a run of the program, each lift says the work of the week the run is in.
    package init(
        of program: Program,
        maxes: [Exercise.ID: Double],
        progress: RunProgress? = nil,
        measures: Measures = .standard
    ) {
        let currentStep = progress?.week.map { $0 - 1 }
        lifts = program.mainLifts.map { lift in
            let max = maxes[lift.lift.id]
            // A lift with no work written for the week reads as it does with no run.
            let current = currentStep.flatMap { lift.weeks.indices.contains($0) ? $0 : nil }
            return LiftRow(
                id: lift.lift.id,
                name: lift.lift.name,
                line: current.map {
                    ProgressionText.thisWeek(lift.weeks[$0], max: max, lift: lift.lift, measures: measures)
                }
                    ?? ProgressionText.span(of: program.weeks(of: lift), max: max, lift: lift.lift, measures: measures),
                steps: Self.steps(of: lift),
                currentStep: current
            )
        }
        let inPounds = program.mainLifts.contains { maxes[$0.lift.id] != nil }
        note = inPounds ? (progress == nil ? "From your est. 1RM" : "Planned weight") : nil
        // The row counts what its sheet lists, for the same week, and is gone when that is none (J10).
        let listed = program.accessoryCount(inWeek: program.accessoriesWeek(during: progress))
        accessories = listed > 0 ? AccessoriesRow(of: program, count: listed, currentBlock: progress?.block) : nil
    }

    /// A lift that never changes is a flat line, half way up.
    private static func steps(of lift: MainLift) -> [Double?] {
        let percents = lift.weeks.map { ProgressionText.planned($0)?.percent }
        guard let lowest = percents.compactMap(\.self).min(), let highest = percents.compactMap(\.self).max() else {
            return percents
        }
        let flat = 0.5
        return percents.map { percent in
            percent.map { highest > lowest ? ($0 - lowest) / (highest - lowest) : flat }
        }
    }
}

nonisolated extension ProgramProgression.AccessoriesRow {
    /// `count` is how many the sheet the row opens lists. `currentBlock` is the block a run is in, by its place
    /// from 0. Nil with no run, and outside its weeks.
    fileprivate init(of program: Program, count: Int, currentBlock: Int?) {
        title = count == 1 ? "1 accessory" : "\(count) accessories"
        let rule = ProgressionText.stepUp
        let stated =
            currentBlock.map { (name: "This block", block: program.blocks[$0]) }
            ?? program.blocks.first { $0.accessories != nil }.map { (name: $0.name, block: $0) }
        if let stated, let work = stated.block.accessories {
            line = "\(stated.name) \(work) · \(rule)"
        } else {
            line = rule.prefix(1).uppercased() + rule.dropFirst()
        }
    }
}
