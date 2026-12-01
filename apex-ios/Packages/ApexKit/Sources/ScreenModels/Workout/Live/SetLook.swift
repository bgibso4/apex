/// How a set's row and its tick look (APEX README, "set ticks"; the live demo's row colours).
public nonisolated enum SetLook: Equatable, Sendable {
    /// Can be logged, or not yet (a weight to enter first): the grey ring, grey numbers.
    case available
    /// The earliest set not logged: the accent ring, white numbers.
    case next
    /// A timed set running: the accent ring with ■, white numbers.
    case running
    /// Logged: the moss tick, the numbers dimmed.
    case logged
}
