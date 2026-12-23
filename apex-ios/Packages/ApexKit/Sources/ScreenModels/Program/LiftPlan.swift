import Training

/// A main lift's sheet: its weeks grouped by block, each with its sets and reps, its percentage and its weight.
/// Design: APEX README, Program overview ("a lift opens its sheet …: the weeks grouped by block, a card per block
/// with the scheme on the label's right, this week tinted") and Program preview ("the percentage in dim grey beside
/// each week's weight", overview-decisions 15c). The two demos draw the sheet differently, and each state follows
/// its own: with a run a block's label carries its sets and reps alone and a weight stands with no percentage.
public nonisolated struct LiftPlan: Equatable, Identifiable, Sendable {
    public struct Block: Equatable, Identifiable, Sendable {
        /// The block's place in the program, from 0.
        public let id: Int
        public let name: String
        /// The block's working weeks: "5×5 · 70 → 75%". In a run, their sets and reps: "4×8 → 4×6".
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
        /// "72.5%", beside the weight. Nil where the percentage is the week's amount, for a week that tests, and
        /// in a run.
        public let percent: String?
        /// "265 lb", "+29 lb" for a load added to the body; the percentage for a lift with no est. 1RM; "Test" for a week that tests.
        public let value: String
        /// How the week stands in the run: one behind it is drawn grey and the one it is in tinted. Plain with no
        /// run.
        public let fill: WeekBar.Fill

        public init(
            id: Int,
            week: String,
            scheme: String,
            isDeload: Bool,
            percent: String?,
            value: String,
            fill: WeekBar.Fill = .plain
        ) {
            self.id = id
            self.week = week
            self.scheme = scheme
            self.isDeload = isDeload
            self.percent = percent
            self.value = value
            self.fill = fill
        }
    }

    public let id: Exercise.ID
    public let title: String
    /// "In Summit · from your est. 1RM 368 lb"; in a run, "Planned in Pillars · from your est. 1RM 368 lb"; for a load
    /// added to the body, "Planned in Pillars · added weight" (the overview demo's).
    public let line: String
    public let blocks: [Block]

    /// `max` is the lift's est. 1RM in pounds. Nil when it has none: its weeks then read in percentages. Weights
    /// are shown in `measures`. `progress` is a run of the program. Nil for a program with none.
    package init(
        of lift: MainLift,
        in program: Program,
        max: Double?,
        progress: RunProgress? = nil,
        measures: Measures = .standard
    ) {
        id = lift.lift.id
        title = lift.lift.name
        let source =
            max.map { max in
                switch lift.lift.weight {
                case .none, .whole: "from your est. 1RM \(measures.wholeWeightWithUnit(max))"
                // The overview demo's Weighted Pull-up sheet: its weeks are the weight on the belt.
                case .added: "added weight"
                }
            } ?? "no est. 1RM yet"
        line = "\(progress == nil ? "In" : "Planned in") \(program.name) · \(source)"
        blocks = program.blocks.enumerated().map { index, block in
            let weeks = program.weeks(of: lift, inBlock: index)
            return Block(
                id: index,
                name: block.name,
                note: progress == nil
                    ? ProgressionText.span(of: weeks, max: nil, lift: lift.lift, measures: measures)
                    : ProgressionText.schemes(of: weeks),
                rows: zip(program.weeks(ofBlock: index), weeks).map { number, week in
                    Row(number: number, week: week, of: lift.lift, max: max, progress: progress, measures: measures)
                }
            )
        }
    }
}

nonisolated extension LiftPlan.Row {
    fileprivate init(
        number: Int,
        week: ProgressionText.Week,
        of lift: Exercise,
        max: Double?,
        progress: RunProgress?,
        measures: Measures
    ) {
        let planned = ProgressionText.planned(week.work)
        let percent = planned.map { ProgressionText.percent($0.percent) }
        let weight = planned.flatMap { planned in
            max.map { measures.loadWithUnit(measures.plannedWeight(percent: planned.percent, of: $0), as: lift.weight) }
        }
        self.init(
            id: number,
            week: "Week \(number)",
            scheme: ProgressionText.scheme(of: week.work),
            isDeload: week.isDeload,
            percent: weight == nil || progress != nil ? nil : percent,
            value: weight ?? percent ?? "Test",
            fill: progress?.fill(ofWeek: number) ?? .plain
        )
    }
}
