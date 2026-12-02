import Training

/// A session's warm-up protocols, or its post-workout ones, on Session detail: each done or not (2a: "pre and post
/// groups, done check per protocol").
public nonisolated struct SessionProtocolGroup: Equatable, Sendable {
    public struct Item: Equatable, Sendable {
        public let name: String
        public let isDone: Bool
    }

    /// Which of the session's lists it is: what a tick in Edit session is of.
    public let part: ProtocolPart
    /// "Warm-up", "Post-workout".
    public let label: String
    public let items: [Item]

    init(_ part: ProtocolPart, _ list: [TrainingProtocol], ticked: Set<ProtocolTick>) {
        self.part = part
        label =
            switch part {
            case .warmUp: "Warm-up"
            case .postWorkout: "Post-workout"
            }
        items = list.map { Item(name: $0.name, isDone: ticked.contains(ProtocolTick(part, $0.name))) }
    }
}
