import Training

/// A session of a run on a day: the session, and the week of the program it belongs to, which says what that week
/// asks of its exercises.
nonisolated struct RunSession: Equatable, Sendable {
    let session: Program.Session
    /// The week of the program, from 1.
    let week: Int
}
