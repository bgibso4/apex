import Training

/// Which card is at the top of Home. It changes when the program's state does (one is started, paused, resumed,
/// finished or ended, the read fails), never with the day alone: a workout day and a rest day are the same card.
/// Home fades its top card in when this changes (APEX README, Program screens motion).
public nonisolated enum HomeTopCard: Hashable, Sendable {
    case noProgram
    /// Resume in No Active Program's place, while a workout without a program is open.
    case resumeWithoutProgram
    /// Today, in the program the app is on.
    case program(Program.ID)
    /// Resume, while a workout is open.
    case resume(Program.ID)
    /// The evening card, once today's workout is done.
    case evening(Program.ID)
    /// The paused card, in Today's place.
    case paused(Program.ID)
    /// Up next, once the run is past its last week.
    case upNext(Program.ID)
    case failed
}
