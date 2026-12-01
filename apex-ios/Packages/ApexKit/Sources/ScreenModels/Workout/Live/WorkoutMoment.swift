/// The moments of a live workout a haptic marks (decisions spec, 2: the nine moments), each with the tap Ben picked
/// in the device lab on his phone (2026-12-01; `design/README.md`, "Decided on the phone"). The one place the
/// picks live.
public nonisolated enum WorkoutMoment: Sendable {
    case finished
    // periphery:ignore - Ben's pick, recorded before its moment exists (PRs, segment 6)
    /// A logged set that is a PR: success in place of the set's own tap. PRs come with segment 6.
    case personalRecord
    case protocolTicked
    case setLogged
    case setUnlogged
    /// The rest reaching zero with the app open.
    case restAtZero
    /// Each step of the RPE slider.
    case rpeStep
    // periphery:ignore - Ben's pick, recorded before its moment exists (timed sets, the next pull request)
    /// A timed set starting, stopping and running out.
    case timedSet
    // periphery:ignore - Ben's pick, recorded before its moment exists (Reorder is not built)
    /// Reorder's pick-up and drop.
    case reorder

    /// What it plays; nil plays nothing.
    public var tap: HapticTap? {
        switch self {
        case .finished, .personalRecord: .success
        case .protocolTicked, .setLogged, .rpeStep, .timedSet: .selection
        case .setUnlogged: nil
        case .restAtZero: .firm
        case .reorder: .light
        }
    }
}

/// The tap a moment last played, and how many have played: a new value each time, so the screen's
/// `sensoryFeedback` plays the same tap twice in a row.
public nonisolated struct Felt: Equatable, Sendable {
    public let tap: HapticTap
    public let count: Int
}
