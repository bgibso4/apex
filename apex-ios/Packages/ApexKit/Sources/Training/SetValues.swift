/// The numbers of a set, each nil when the set has none: pounds as entered and never rounded (Ben, 2026-12-01,
/// 10), reps, seconds, meters. A round of a circuit has none.
public struct SetValues: Equatable, Sendable {
    public var pounds: Double?
    public var reps: Int?
    public var seconds: Int?
    public var meters: Int?
    /// The weight as typed, when it was typed in kilograms (issue 262, 4); `pounds` then holds it converted, and is
    /// what every reader works from.
    public var kilograms: Double?

    public init(
        pounds: Double? = nil, reps: Int? = nil, seconds: Int? = nil, meters: Int? = nil, kilograms: Double? = nil
    ) {
        self.pounds = pounds
        self.kilograms = kilograms
        self.reps = reps
        self.seconds = seconds
        self.meters = meters
    }
}
