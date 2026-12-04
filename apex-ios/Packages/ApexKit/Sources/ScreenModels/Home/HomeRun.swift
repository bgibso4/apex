import Core
import Training

/// Home with a program active: what its cards show of the run the app is on, on a day. Every day here is the
/// run's (`RunProgress.planned`), never the program's own weekday: a pause or a changed week moves them.
/// Design: home-decisions, the Locked table; the Home demo (design/export/app/home.dc.html).
public nonisolated struct HomeRun: Equatable, Sendable {
    public let programID: Program.ID
    /// The line under the wordmark: "Pillars · Week 3 of 11 · Hypertrophy".
    public let subheader: String
    /// The card in Today's place.
    public let today: TodayCard
    /// Above Today's place once the run is past its last week: the celebration card (Home Explorations 13f). Nil
    /// before, and while the run's finished workouts are not read (`ProgramsModel.runHistory`).
    public let celebration: ProgramComplete?
    /// This week: seven days.
    public let week: [WeekStripDay]
    /// The Program card: the program as a column per week, each filled by the share of its sessions done, and where
    /// the run is ("Week 3 of 11"), as Programs' active card says it (`ProgramCard(logging:)`). Past the run's last
    /// week Home's card says more than Programs' (`programNote`).
    public let card: ProgramCard
    /// At the right of the Program card's header, where the run is: "Week 3 of 11", "Paused · Week 3 of 11". Once
    /// the run is past its last week, how long the program ran and when, as the design's card for a finished
    /// program says it (Home Explorations 13f: "11 weeks · Aug 3 – Oct 18"). Nil before the run's first day.
    public let programNote: String?
    /// Under the Program card's columns: Adherence · PRs · Sessions, of the sessions due before today (today's is
    /// not missed yet) (`RunStats`).
    public let stats: [Stat]

    /// `open` is the workout in progress, if one is: Resume then holds Today's place. `finished` is the run's
    /// finished workouts with their numbers, newest first, for the evening card, the celebration card and the
    /// Program card's PRs; nil when they were not read. `days` are what was done on which day, whatever the run.
    init(progress: RunProgress, open: WorkoutRecord? = nil, finished: [HistoryEntry]? = nil, days: WeekStripDay.Days) {
        let planned = progress.planned
        let card = ProgramCard(logging: progress)
        programID = card.id
        self.card = card
        programNote = card.tag ?? progress.ran
        subheader = progress.subheader
        today = TodayCard(progress, planned: planned, open: open, finished: finished ?? [])
        celebration = finished.flatMap { ProgramComplete(progress, history: $0) }
        week = WeekStripDay.week(of: progress, planned: planned, meaning: .date, days: days)
        stats = RunStats.of(progress, endingOn: progress.today.adding(days: -1), history: finished)
    }
}
