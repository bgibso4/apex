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
        let planned = progress.planned
        programID = card.id
        self.card = card
        subheader = progress.subheader
        today = TodayCard(progress, planned: planned)
        week = WeekStripDay.week(of: progress, planned: planned)
    }
}
