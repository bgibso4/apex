/// The two lists of protocols a session has: before its exercises and after them.
public enum ProtocolPart: String, Equatable, Hashable, Sendable {
    case warmUp = "warm-up"
    case postWorkout = "post-workout"
}
