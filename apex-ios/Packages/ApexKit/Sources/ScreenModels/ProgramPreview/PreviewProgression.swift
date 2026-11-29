import Training

/// The preview's Progression tab: every main lift's plan across the program, and the Accessories row. The Blocks
/// rows under them are the model's `blocks`. Design: APEX README, Program preview (overview-decisions, 15a).
public nonisolated struct PreviewProgression: Equatable, Sendable {
    public struct LiftRow: Equatable, Identifiable, Sendable {
        public let id: Lift.ID
        public let name: String
        /// "5×5 · 260 lb → 3×2 · 340 lb", or in percentages for a lift with no est. 1RM.
        public let line: String
        /// The step line: one per week, how high the week's percentage sits between the lift's lowest (0) and
        /// highest (1). Nil for a week that plans no weight.
        public let steps: [Double?]
    }

    public struct AccessoriesRow: Equatable, Sendable {
        /// "8 accessories".
        public let title: String
        /// "Base 3×10–12 · step up when easy": the first block's work, and the app's rule.
        public let line: String
    }

    /// "From your est. 1RM", at the right of the Main lifts label. Nil when no lift reads in pounds.
    public let note: String?
    public let lifts: [LiftRow]
    /// Nil for a program with no accessories.
    public let accessories: AccessoriesRow?

    /// `maxes` is the est. 1RM, in pounds, of every lift that has one.
    package init(of program: Program, maxes: [Lift.ID: Double]) {
        lifts = program.mainLifts.map { lift in
            LiftRow(
                id: lift.lift.id,
                name: lift.lift.name,
                line: ProgressionText.span(of: program.weeks(of: lift), max: maxes[lift.lift.id]),
                steps: Self.steps(of: lift)
            )
        }
        note = program.mainLifts.contains { maxes[$0.lift.id] != nil } ? "From your est. 1RM" : nil
        accessories = program.accessoryCount > 0 ? AccessoriesRow(of: program) : nil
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

nonisolated extension PreviewProgression.AccessoriesRow {
    fileprivate init(of program: Program) {
        title = program.accessoryCount == 1 ? "1 accessory" : "\(program.accessoryCount) accessories"
        let rule = ProgressionText.stepUp
        if let block = program.blocks.first(where: { $0.accessories != nil }), let work = block.accessories {
            line = "\(block.name) \(work) · \(rule)"
        } else {
            line = rule.prefix(1).uppercased() + rule.dropFirst()
        }
    }
}
