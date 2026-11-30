import Core

/// A program whose run has ended: what Home names when no program is active.
nonisolated struct EndedProgram: Equatable, Sendable {
    let name: String
    /// The run's last day.
    let endedOn: Day
}
