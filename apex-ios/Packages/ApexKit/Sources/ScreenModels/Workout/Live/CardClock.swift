/// The clock at an exercise card's right: the timed set running, counting down, or the rest after a set (APEX
/// README, "Workout session, timed sets").
public nonisolated struct CardClock: Equatable, Sendable {
    /// "Rest" over a rest on a timed card; nil for the bare time.
    public let label: String?
    /// "0:32", "1:42".
    public let time: String
    /// A rest, which a tap skips; the set running is not stopped by it.
    public let isRest: Bool

    public init(label: String?, time: String, isRest: Bool) {
        self.label = label
        self.time = time
        self.isRest = isRest
    }
}
