/// What Home shows of the program the app is on.
public nonisolated enum HomeProgram: Equatable, Sendable {
    /// A program is active: Home's cards for its run.
    case active(HomeRun)
    /// No program is active, and one has ended: No Active Program naming it, This week and its card.
    case ended(HomeEndedRun)
    /// No program is active and none has ended (or the one that did is not in this build): No Active Program alone.
    case none
}

extension HomeProgram {
    /// The eyebrow above No Active Program: what ended and when ("Pillars ended Aug 20"). Nil with a program active,
    /// and when none has ended.
    public var endedLine: String? {
        if case .ended(let ended) = self { ended.eyebrow } else { nil }
    }
}
