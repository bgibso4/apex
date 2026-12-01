/// What was done in an exercise the last time it was logged: the sets of the latest finished workout that logged
/// it, by their numbers (a set skipped then has none), and the RPE it was given there (none when it was not rated). An exercise's own history, whichever
/// program it was done in. A later set starts from it: an accessory's weight (Ben, 2026-12-01, 5A), and the
/// card's "Last …" line.
public struct LastTime: Equatable, Sendable {
    public let sets: [Int: SetValues]
    public let rpe: Int?

    public init(sets: [Int: SetValues], rpe: Int?) {
        self.sets = sets
        self.rpe = rpe
    }

    /// The sets in their order.
    public var inOrder: [SetValues] { sets.sorted { $0.key < $1.key }.map(\.value) }

    /// What set `number` starts from: the same set then, else the last set done before it then (a set skipped,
    /// or more sets today), else the first.
    public func values(forSet number: Int) -> SetValues? {
        sets[number] ?? sets.filter { $0.key < number }.max { $0.key < $1.key }?.value ?? inOrder.first
    }
}
