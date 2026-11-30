import Core

/// A run that has ended: which program, and its last day.
public struct EndedRun: Equatable, Sendable {
    public let programID: Program.ID
    public let endedOn: Day

    public init(programID: Program.ID, endedOn: Day) {
        self.programID = programID
        self.endedOn = endedOn
    }
}
