import Core

/// A program whose run has ended: what Home names when no program is active.
nonisolated struct EndedProgram: Equatable, Sendable {
    let name: String
    /// The run's last day.
    let endedOn: Day

    /// The line above the "No Active Program" card (home-decisions 13d): "Pillars ended Aug 20".
    var line: String { "\(name) ended \(endedOn.monthAndDay)" }
}
