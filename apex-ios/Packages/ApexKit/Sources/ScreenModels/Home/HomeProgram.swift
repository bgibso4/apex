/// What Home shows of the program the app is on.
public nonisolated enum HomeProgram: Equatable, Sendable {
    /// The active program, as its card in Programs. Home's own cards for a program come with Home's next segment.
    case active(ProgramCard)
    /// No program is active. The eyebrow names the program that last ended and its day; nil when none has.
    case none(eyebrow: String?)
}
