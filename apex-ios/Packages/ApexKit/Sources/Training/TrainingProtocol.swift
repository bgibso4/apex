/// A protocol done before or after a session's exercises: a warm-up, or post-workout work. It is ticked as a whole,
/// never logged set by set (APEX README, Workout session: "one card with a row per protocol").
public struct TrainingProtocol: Equatable, Sendable {
    public let name: String
    /// About how long it takes, as the program states it. Nil when the program states no single number: a
    /// finisher says "5-8 min", which is its `detail`, or no time at all.
    public let minutes: Int?
    /// What it is made of, or how long, in the program's own words: "8 exercises", "Pick 3 to 5", "5-8 min". Nil
    /// for one that is only its time (Jump Rope), and for one that states neither (the finisher "Row").
    public let detail: String?

    public init(_ name: String, minutes: Int? = nil, detail: String? = nil) {
        self.name = name
        self.minutes = minutes
        self.detail = detail
    }
}
