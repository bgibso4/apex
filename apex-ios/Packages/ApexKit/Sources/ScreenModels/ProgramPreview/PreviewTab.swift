/// The two halves of a program's preview, in the order the switch draws them.
public nonisolated enum PreviewTab: CaseIterable, Comparable, Sendable {
    case weeks, progression

    public var title: String {
        switch self {
        case .weeks: "Weeks"
        case .progression: "Progression"
        }
    }
}
