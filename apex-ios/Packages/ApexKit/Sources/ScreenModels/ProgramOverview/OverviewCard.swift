import Training

/// The overview's top card: where the run is, the program as bars with its progress, the week's days, and the
/// run's first and last days. Design: APEX README, Program overview ("Week 3 of 11 · Hypertrophy", a bar per week,
/// the day tiles, then Started · Ends: overview-decisions turns 6, 9 and 11).
public nonisolated struct OverviewCard: Equatable, Sendable {
    /// "Week 3".
    public let headline: String
    /// "of 11 · Hypertrophy", beside the headline.
    public let note: String
    public let bars: [ProgramCard.Block]
    public let days: [DayTile]
    /// Started and Ends. While the run is paused before its last session Ends is "—": the day is not known until
    /// it is resumed.
    public let stats: [Stat]

    package init(_ progress: RunProgress) {
        let program = progress.program
        let run = progress.run
        let hasBegun = progress.today >= run.startedOn
        if let week = progress.week, let block = progress.block {
            headline = "Week \(week)"
            note = "of \(program.weekCount) · \(program.blocks[block].name)"
        } else {
            // Outside the run's weeks there is no week to name. Neither state is designed: a program scheduled
            // but not begun waits for its mock, and a finished one is Program complete's.
            headline = hasBegun ? "Finished" : "Starts \(run.startedOn.monthAndDay)"
            note = "· \(program.weekCount == 1 ? "1 week" : "\(program.weekCount) weeks")"
        }
        bars = ProgramCard.Block.all(of: program, progress: progress)
        days = DayTile.week(of: program, run: run)
        stats = [
            Stat(value: run.startedOn.monthAndDay, label: hasBegun ? "Started" : "Starts"),
            Stat(value: run.lastDay(of: program)?.monthAndDay ?? RunProgress.undated, label: "Ends"),
        ]
    }
}
