/// What Home shows of the program the app is on.
public nonisolated enum HomeProgram: Equatable, Sendable {
    /// A program is active: Home's cards for its run.
    case active(HomeRun)
    /// No program is active. The eyebrow names the program that last ended and its day; nil when none has.
    case none(eyebrow: String?)
}
