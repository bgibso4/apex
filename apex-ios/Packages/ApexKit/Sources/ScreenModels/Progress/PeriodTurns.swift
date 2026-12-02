/// How many times an arrow has turned a period's page, and whether the last turn went back: what the period's label
/// and its numbers slide in on, and from which side (progress-decisions, motion 23a). Progress and Exercise detail
/// page the same way.
public nonisolated struct PeriodTurns: Equatable, Sendable {
    public private(set) var count = 0
    public private(set) var lastWentBack = false

    public init(count: Int = 0, lastWentBack: Bool = false) {
        self.count = count
        self.lastWentBack = lastWentBack
    }

    mutating func turn(back: Bool) {
        count += 1
        lastWentBack = back
    }
}
