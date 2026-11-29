import Training

/// A main lift's sheet: its weeks grouped by block, each with its sets and reps, its percentage and its weight.
/// Design: APEX README, Program overview ("a lift opens its sheet") and Program preview ("the percentage in dim
/// grey beside each week's weight", overview-decisions 15c).
public nonisolated struct LiftPlan: Equatable, Identifiable, Sendable {
    public struct Block: Equatable, Identifiable, Sendable {
        /// The block's place in the program, from 0.
        public let id: Int
        public let name: String
        /// The block's working weeks: "5×5 · 70 → 75%".
        public let note: String
        public let rows: [Row]
    }

    public struct Row: Equatable, Identifiable, Sendable {
        /// The week's number in the program, from 1.
        public let id: Int
        /// "Week 4".
        public let week: String
        /// "5×5", or "Heavy single".
        public let scheme: String
        public let isDeload: Bool
        /// "72.5%", beside the weight. Nil where the percentage is the week's amount, and for a week that tests.
        public let percent: String?
        /// "265 lb"; the percentage for a lift with no est. 1RM; "Test" for a week that tests.
        public let value: String

        public init(id: Int, week: String, scheme: String, isDeload: Bool, percent: String?, value: String) {
            self.id = id
            self.week = week
            self.scheme = scheme
            self.isDeload = isDeload
            self.percent = percent
            self.value = value
        }
    }

    public let id: Lift.ID
    public let title: String
    /// "In Summit · from your est. 1RM 368 lb".
    public let line: String
    public let blocks: [Block]

    /// `max` is the lift's est. 1RM in pounds. Nil when it has none: its weeks then read in percentages.
    package init(of lift: MainLift, in program: Program, max: Double?) {
        id = lift.lift.id
        title = lift.lift.name
        let source = max.map { "from your est. 1RM \(ProgressionText.pounds(Int($0.rounded())))" } ?? "no est. 1RM yet"
        line = "In \(program.name) · \(source)"
        blocks = program.blocks.enumerated().map { index, block in
            let weeks = program.weeks(of: lift, inBlock: index)
            return Block(
                id: index,
                name: block.name,
                note: ProgressionText.span(of: weeks, max: nil),
                rows: zip(program.weeks(ofBlock: index), weeks).map { number, week in
                    Row(number: number, week: week, max: max)
                }
            )
        }
    }
}

nonisolated extension LiftPlan.Row {
    fileprivate init(number: Int, week: ProgressionText.Week, max: Double?) {
        let planned = ProgressionText.planned(week.work)
        let percent = planned.map { ProgressionText.percent($0.percent) }
        let weight = planned.flatMap { planned in
            max.map { ProgressionText.pounds(PlannedWeight.pounds(percent: planned.percent, of: $0)) }
        }
        self.init(
            id: number,
            week: "Week \(number)",
            scheme: ProgressionText.scheme(of: week.work),
            isDeload: week.isDeload,
            percent: weight == nil ? nil : percent,
            value: weight ?? percent ?? "Test"
        )
    }
}
