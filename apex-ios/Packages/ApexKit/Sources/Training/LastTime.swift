/// What was done in an exercise the last time it was logged: the sets of the latest finished workout that logged
/// it, in order, and the RPE it was given there (none when it was not rated). An exercise's own history, whichever
/// program it was done in. A later set starts from it: an accessory's weight (Ben, 2026-12-01, 5A), and the
/// card's "Last …" line.
public struct LastTime: Equatable, Sendable {
    public let sets: [SetValues]
    public let rpe: Int?

    public init(sets: [SetValues], rpe: Int?) {
        self.sets = sets
        self.rpe = rpe
    }
}
