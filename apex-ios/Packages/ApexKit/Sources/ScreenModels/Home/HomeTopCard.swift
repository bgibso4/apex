import Training

/// Which card is at the top of Home. It changes when the program's state does (one is started, one ends, the read
/// fails), never with the day: Home fades its top card in when this changes (APEX README, Program screens motion).
public nonisolated enum HomeTopCard: Hashable, Sendable {
    case noProgram
    /// The card of the program the app is on.
    case program(Program.ID)
    case failed
}
