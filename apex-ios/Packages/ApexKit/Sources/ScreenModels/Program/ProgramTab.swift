/// The two halves of a program's screen, its preview or its overview, in the order the switch draws them.
public nonisolated enum ProgramTab: CaseIterable, Comparable, Sendable {
    case weeks, progression

    public var title: String {
        switch self {
        case .weeks: "Weeks"
        case .progression: "Progression"
        }
    }
}
