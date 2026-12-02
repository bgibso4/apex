/// What kind of day a session is: History's quick pills (Upper, Lower, Runs) and its Session filter. A program
/// states it for each of its sessions, by hand, and it is never read from a session's name.
public enum SessionKind: CaseIterable, Hashable, Sendable {
    case upper, lower, fullBody, run

    public var name: String {
        switch self {
        case .upper: "Upper"
        case .lower: "Lower"
        case .fullBody: "Full body"
        case .run: "Run"
        }
    }
}
