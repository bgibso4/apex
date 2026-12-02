import Core
import Training

/// The celebration card above Up next once a run is past its last week: an earned card, the same moss for every
/// finish. Design: Home Explorations 13f (structure, Locked), the owner's call on 14 (the phase bar and Adherence ·
/// PRs · Best streak), 15a (no penalty for low adherence) and the bar of 19b and 17a. Its tap opens the Program
/// summary (summary-decisions, inherited: "whole card is the tap target", 20e).
public nonisolated struct ProgramComplete: Equatable, Sendable {
    public let eyebrow = "✓ Program complete"
    /// The program's name.
    public let name: String
    /// How long it ran and when: "11 weeks · Aug 3 – Oct 18" (`RunProgress.ran`).
    public let ran: String
    /// A bar per week in its blocks, each filled in moss by the share of its sessions done, as the ended
    /// program's card fills its columns (`ProgramCard(ended:on:)`).
    public let blocks: [ProgramCard.Block]
    /// Adherence · PRs · Best streak (segment 7's plan, rule taken 7).
    public let stats: [SummaryStat]

    /// Of the run `progress`, with `history` its finished workouts as History knows them (`HistoryEntry`: each PR
    /// judged against every workout before it). Nil until the run is past its last week.
    init?(_ progress: RunProgress, history: [HistoryEntry]) {
        guard let ran = progress.ran, let last = progress.run.lastDay(of: progress.program) else { return nil }
        name = progress.program.name
        self.ran = ran
        blocks = ProgramCard(ended: progress, on: last).blocks
        stats = Self.stats(of: progress, endingOn: last, history: history)
    }

    /// Adherence · PRs · Best streak of the run `progress` whose last day is `last`, with `history` its finished
    /// workouts as History knows them. The Program summary's top card says the same (summary-decisions, turn 3).
    static func stats(of progress: RunProgress, endingOn last: Day, history: [HistoryEntry]) -> [SummaryStat] {
        let adherence = progress.adherence(endingOn: last)
        // Rounded, but never to 100% with a session missed: 199 of 200 reads "99%".
        let percent = adherence < 1 ? min(Int((adherence * 100).rounded()), 99) : 100
        // The Program summary's Personal records rows (summary-decisions, after turn 10).
        let records = RunRecords.count(of: history)
        let streak = progress.bestStreak(endingOn: last)
        return [
            SummaryStat([.number("\(percent)"), .unit("%")], label: "Adherence"),
            SummaryStat([.number("\(records)")], label: records == 1 ? "PR" : "PRs"),
            SummaryStat([.number("\(streak)"), .unit(streak == 1 ? " wk" : " wks")], label: "Best streak"),
        ]
    }
}
