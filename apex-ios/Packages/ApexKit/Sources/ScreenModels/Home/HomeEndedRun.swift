import Core

/// Home with no program active, after one has ended: the Home demo's `Ended` (design/export/app/home.dc.html,
/// `psEnded`; home-decisions turns 14, 15 and 19a). No Active Program names what ended, This week keeps what was
/// done, and the ended program's card closes the page. Ben, 2026-12-01: "if you've never done a program maybe you
/// wouldn't see that card, but if you have a historical program you should."
public nonisolated struct HomeEndedRun: Equatable, Sendable {
    /// Above "No Active Program": "Pillars ended Aug 20".
    public let eyebrow: String
    /// This week: seven days of the calendar's week, as with the run active, but nothing after its last day is
    /// planned, so nothing there is ringed.
    public let week: [WeekStripDay]
    /// The ended program's card: its name, and each week's column filled by the share of its sessions done.
    public let card: ProgramCard
    /// At the card's right: "Ended Aug 20".
    public let note: String
    /// Under the card's columns: Adherence · PRs · Sessions, counted up to the day it ended (`RunStats`).
    public let stats: [Stat]

    /// `history` is the run's finished workouts as History knows them; nil when they were not read. `days` are what was
    /// done on which day, whatever the run.
    init(_ ended: EndedProgram, history: [HistoryEntry]?, days: WeekStripDay.Days) {
        let progress = ended.progress
        let last = ended.endedOn
        eyebrow = ended.line
        week = WeekStripDay.week(
            of: progress, planned: progress.planned(through: last), meaning: .date, days: days)
        card = ProgramCard(ended: progress)
        note = "Ended \(last.monthAndDay)"
        stats = RunStats.of(progress, endingOn: last, history: history)
    }
}
