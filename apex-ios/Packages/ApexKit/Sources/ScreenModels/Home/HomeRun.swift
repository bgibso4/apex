import Core
import Training

/// Home with a program active: what its cards show of the run the app is on, on a day. Every day here is the
/// run's (`ProgramRun.sessions(of:)`), never the program's own weekday: a pause or a changed week moves them.
/// Design: home-decisions, the Locked table; the Home demo (design/export/app/home.dc.html).
public nonisolated struct HomeRun: Equatable, Sendable {
    public let programID: Program.ID
    /// The line under the wordmark: "Pillars · Week 3 of 11 · Hypertrophy".
    public let subheader: String
    /// The card in Today's place.
    public let today: TodayCard
    /// This week: seven days.
    public let week: [WeekStripDay]
    /// The Program card: the program as the bars of its weeks, and where the run is ("Week 3 of 11"). The same
    /// value Programs draws its active card from, so the two never disagree.
    public let card: ProgramCard

    init(card: ProgramCard, progress: RunProgress) {
        // The run's sessions by the day each is on. One with no day (past an open pause) is on none.
        var planned: [Day: [Program.Session]] = [:]
        for scheduled in progress.run.sessions(of: progress.program) {
            guard let day = scheduled.day else { continue }
            planned[day, default: []].append(scheduled.session)
        }
        programID = card.id
        self.card = card
        subheader = Self.subheader(progress)
        today = TodayCard(progress, planned: planned)
        week = WeekStripDay.week(of: progress, planned: planned.mapValues { $0.map(\.name) })
    }

    /// The program, the week the run is in, then where that leaves it: paused, complete (home-decisions 13f), or
    /// the block it is in. A program of one block names none (the Home demo's `single`), and a run outside its
    /// weeks has no week to say.
    private static func subheader(_ progress: RunProgress) -> String {
        let program = progress.program
        let state: String? =
            if progress.pausedSince != nil {
                "Paused"
            } else if progress.isFinished {
                "Complete"
            } else if program.blocks.count > 1 {
                progress.block.map { program.blocks[$0].name }
            } else {
                nil
            }
        return [program.name, progress.weekOfProgram, state].compactMap(\.self).joined(separator: " · ")
    }
}
