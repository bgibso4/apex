import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Past programs (issue 285; decisions 2026-12-04-past-programs): every ended run, by the year it ended, each card the
/// Programs card turned to the past with its Program summary's own numbers; pushed from Programs' history button over
/// Home and from Progress's Past programs card, a card opening that run's summary on the same path.
struct PastProgramsModelTests: SummaryTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private struct Unexpected: Error {}

    private func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    private func model(_ storage: (any AppStorage)? = nil) -> PastProgramsModel {
        home(storage).programs.pastPrograms(recovery: nil)
    }

    private func years(_ model: PastProgramsModel) throws -> [PastProgramsYear] {
        guard case .loaded(let years) = model.years else { throw Unexpected() }
        return years
    }

    /// `program` run from `first` to `last`.
    private func ran(_ program: String, from first: String, to last: String) throws {
        try fixture.store.startRun(of: program, on: try day(first))
        try fixture.store.endRun(on: try day(last))
    }

    /// The card's stats as they read: "52 / 55 Sessions".
    private func stats(_ run: PastRun) -> [String] { run.card.stats.map { "\($0.value) \($0.label)" } }

    @Test func noRunEndedIsNoYear() throws {
        try fixture.store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = model()

        #expect(try years(model).isEmpty)
        #expect(model.latest == nil)
    }

    /// By the year each ended, the newest first; the run the app is on is not one.
    @Test func theRunsAreByTheYearTheyEndedTheNewestFirst() throws {
        try ran("summit", from: "2025-09-07", to: "2025-11-20")
        try ran("anchor", from: "2026-01-04", to: "2026-03-20")
        try ran("pillars", from: "2026-08-02", to: "2026-08-20")
        try fixture.store.startRun(of: "rebuild", on: try day("2026-09-06"))
        let model = model()

        let years = try years(model)

        #expect(years.map(\.year) == ["2026", "2025"])
        #expect(years.map { $0.runs.map(\.card.name) } == [["Pillars", "Anchor"], ["Summit"]])
        #expect(model.latest?.card.name == "Pillars")
        #expect(model.count == 3)
    }

    /// A run that finished is ended only when the next one starts: it is placed by the last day its card shows, its
    /// planned one, never the day it was ended, so its year and its place agree with its dates.
    @Test func aRunIsPlacedByTheLastDayItsCardShows() throws {
        try fixture.store.startRun(of: "anchor", on: try day("2025-11-02"))
        try fixture.store.startRun(of: "pillars", on: try day("2026-01-04"))
        try fixture.store.endRun(on: try day("2026-01-10"))
        let model = model()

        let years = try years(model)

        #expect(years.map(\.year) == ["2026", "2025"])
        #expect(years.map { $0.runs.map(\.card.name) } == [["Pillars"], ["Anchor"]])
        #expect(years.last?.runs.first?.card.eyebrow.hasPrefix("Nov 2 – Dec") == true)
    }

    /// A run of a program this build lacks is left out, its workouts too: the other runs still show.
    @Test func aRunOfAProgramThisBuildLacksIsLeftOutWithItsWorkouts() throws {
        try fixture.store.startRun(of: "pillars", on: try day("2026-08-03"))
        try done(week: 1, session: "lower-strength-squat")
        try fixture.store.startRun(of: "summit", on: try day("2026-09-06"))
        try fixture.store.endRun(on: try day("2026-09-20"))
        let today = fixture.today
        let clock = fixture.clock
        let lacking = ProgramsModel(
            programs: Program.samples.filter { $0.id != "pillars" },
            storage: fixture.store,
            today: { today.day },
            now: { clock.now },
            zone: { .gmt }
        )

        let years = try years(lacking.pastPrograms(recovery: nil))

        #expect(years.flatMap { $0.runs.map(\.card.name) } == ["Summit"])
    }

    /// A run ended early (h-b-list): its dates alone as the eyebrow, "Ended early" in grey, how many weeks of how
    /// many, its sessions done of planned, as its summary counts them.
    @Test func aRunEndedEarlyIsAsTheMockDrawsIt() throws {
        try fixture.store.startRun(of: "pillars", on: try day("2026-08-03"))
        try done(week: 1, session: "lower-strength-squat")
        try done(week: 1, session: "upper-strength-heavy-pull")
        try fixture.store.endRun(on: try day("2026-08-20"))
        let home = home()
        home.openPastPrograms()
        guard case .pastPrograms(let past)? = home.path.last else { throw Unexpected() }

        let run = try #require(past.latest)
        past.open(run)
        guard case .summary(let summary)? = home.path.last, case .loaded(let page) = summary.page else {
            throw Unexpected()
        }

        #expect(run.card.eyebrow == "Aug 3 – Aug 20")
        #expect(run.card.tag == "Ended early")
        #expect(run.card.isTagQuiet)
        #expect(run.card.line == nil)
        #expect(stats(run) == ["2 / \(page.top.planned) Sessions", "\(page.weekCount) of 11 Weeks", "0 PRs"])
        #expect(page.top.dates == "Aug 3 – Aug 20 · Ended")
    }

    /// Its PRs are the summary's: each judged against every workout before it, of any run.
    @Test func aRunsRecordsAreItsSummarys() throws {
        try fixture.store.startRun(of: "pillars", on: try day("2026-08-03"))
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(200, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: lift(210, 5)]])
        try done(week: 2, session: "upper-strength-heavy-pull", sets: ["overhead-press": [1: lift(150, 5)]])
        try fixture.store.endRun(on: try day("2026-08-20"))
        let model = model()

        let run = try #require(model.latest)
        let home = home()
        home.openSummary()
        guard case .summary(let summary)? = home.path.last, case .loaded(let page) = summary.page else {
            throw Unexpected()
        }

        let shown = try #require(page.top.stats.first { $0.label.hasPrefix("PR") })
        #expect(stats(run).last == "\(shown.text) \(shown.label)")
        #expect(shown.text != "0")
    }

    @Test func aFailedReadIsTheFailureNeverNone() throws {
        try ran("pillars", from: "2026-08-02", to: "2026-08-20")
        let ended = FailingStorage(fixture.store)
        ended.failsEndedRead = true
        let history = FailingStorage(fixture.store)
        history.failsHistoryRead = true

        for storage in [ended, history] {
            guard case .failed = model(storage).years else { throw Unexpected() }
        }
    }

    /// A run ended while the page is on the path shows once it is shown again.
    @Test func aRunEndedSinceShowsWhenThePageIsNext() throws {
        try fixture.store.startRun(of: "pillars", on: try day("2026-08-03"))
        let home = home()
        home.openPastPrograms()
        guard case .pastPrograms(let past)? = home.path.last else { throw Unexpected() }
        #expect(past.latest == nil)

        try fixture.store.endRun(on: try day("2026-08-20"))
        home.refresh()
        past.appear()

        #expect(past.count == 1)
    }

    // MARK: - Progress's card

    /// The card's body opens the latest program's summary on Progress's path; its footer row opens the page.
    @Test func progressOpensTheLatestSummaryAndThePage() throws {
        try ran("summit", from: "2025-09-07", to: "2025-11-20")
        try ran("pillars", from: "2026-08-02", to: "2026-08-20")
        let app = try fixture.app()
        app.progress.appear()

        #expect(app.progress.pastPrograms?.count == 2)
        app.progress.openLatestProgram()
        guard case .summary(let summary)? = app.progress.path.last else { throw Unexpected() }
        #expect(summary.title == "Pillars")

        app.progress.openPastPrograms()
        guard case .pastPrograms(let past)? = app.progress.path.last else { throw Unexpected() }
        #expect(past.latest?.card.name == "Pillars")
    }

    /// With none ended the card stays, saying so, and opens nothing.
    @Test func progressWithNoneHasTheCardAndOpensNothing() throws {
        let app = try fixture.app()
        app.progress.appear()

        #expect(app.progress.pastPrograms?.latest == nil)
        app.progress.openLatestProgram()
        #expect(app.progress.path.isEmpty)
    }
}
