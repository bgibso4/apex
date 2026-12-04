/// What was done in an exercise the last time it was logged: the sets of the latest finished workout that logged
/// it, by their numbers (a set skipped then has none), and the RPE it was given there (none when it was not rated). An exercise's own history, whichever
/// program it was done in. A later set starts from it: an accessory's weight (Ben, 2026-12-01, 5A), and the
/// card's "Last …" line.
public struct LastTime: Equatable, Sendable {
    /// Which session of which week of which program it was done in: what its targets were, which the progression
    /// prompt's Down reads it against.
    public struct Origin: Equatable, Sendable {
        public let programID: String
        public let week: Int
        public let sessionID: String

        public init(programID: String, week: Int, sessionID: String) {
            self.programID = programID
            self.week = week
            self.sessionID = sessionID
        }
    }

    public let sets: [Int: SetValues]
    public let rpe: Int?
    /// Where it was done. Nil when not known.
    public let origin: Origin?
    /// The weight or set time Ben took for next session at the progression prompt (✓), which every set of an
    /// accessory then starts from. Nil when he took none.
    public let taken: Progression.Target?
    /// How many sets Edit sets left it then, in place of its plan's; nil for the plan's count. What "a planned set
    /// not done" is counted against (`Progression.wasHard`).
    public let plannedSets: Int?

    public init(
        sets: [Int: SetValues],
        rpe: Int?,
        origin: Origin? = nil,
        taken: Progression.Target? = nil,
        plannedSets: Int? = nil
    ) {
        self.sets = sets
        self.rpe = rpe
        self.origin = origin
        self.taken = taken
        self.plannedSets = plannedSets
    }

    /// The sets in their order.
    public var inOrder: [SetValues] { sets.sorted { $0.key < $1.key }.map(\.value) }

    /// What set `number` starts from: the same set then, else the last set done before it then (a set skipped,
    /// or more sets today), else the first.
    public func values(forSet number: Int) -> SetValues? {
        sets[number] ?? sets.filter { $0.key < number }.max { $0.key < $1.key }?.value ?? inOrder.first
    }

    /// What set `number` of an exercise added from last time starts from: `values(forSet:)`, its time the one taken
    /// (✓) when one was, as a planned timed set's is (plan 2026-12-03-timed-progression, NEEDS BEN 1).
    func valuesTaken(forSet number: Int) -> SetValues? {
        guard var values = values(forSet: number) else { return nil }
        if let seconds = taken?.seconds, values.seconds != nil { values.seconds = seconds }
        return values
    }
}
