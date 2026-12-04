import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Past programs' read (issue 285): every ended run, by the year it ended, each as its Program summary reports it.
/// No way in yet: where the list sits is Ben's pick (fix1's plan, `build/fix1/plans/past-programs.md`).
struct PastProgramsModelTests: SummaryTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private struct Unexpected: Error {}

    private func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    private func model(_ storage: (any AppStorage)? = nil, programs: [Program] = Program.samples) throws
        -> PastProgramsModel
    {
        PastProgramsModel(storage: storage ?? fixture.store, programs: programs, today: try day("2026-10-17"))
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

    @Test func noRunEndedIsNoYear() throws {
        try fixture.store.startRun(of: "pillars", on: try day("2026-08-03"))

        #expect(try years(model()).isEmpty)
    }

    /// By the year each ended, the newest first; the run the app is on is not one.
    @Test func theRunsAreByTheYearTheyEndedTheNewestFirst() throws {
        try ran("summit", from: "2025-09-07", to: "2025-11-20")
        try ran("anchor", from: "2026-01-04", to: "2026-03-20")
        try ran("pillars", from: "2026-08-02", to: "2026-08-20")
        try fixture.store.startRun(of: "rebuild", on: try day("2026-09-06"))

        let years = try years(model())

        #expect(years.map(\.year) == ["2026", "2025"])
        #expect(years.map { $0.runs.map(\.name) } == [["Pillars", "Anchor"], ["Summit"]])
    }

    /// A run ended early: the summary's own dates, sessions and weeks.
    @Test func aRunEndedEarlyIsAsItsSummarySaysIt() throws {
        try fixture.store.startRun(of: "pillars", on: try day("2026-08-03"))
        try done(week: 1, session: "lower-strength-squat")
        try done(week: 1, session: "upper-strength-heavy-pull")
        try fixture.store.endRun(on: try day("2026-08-20"))
        let model = try model()

        let run = try #require(try years(model).first?.runs.first)
        guard case .loaded(let summary) = model.summary(of: run, recovery: nil).page else { throw Unexpected() }

        #expect(run.dates == "Aug 3 – Aug 20 · Ended")
        #expect(run.dates == summary.top.dates)
        #expect(run.done == 2)
        #expect(run.planned == summary.top.planned)
        #expect(run.weeks == summary.weekCount)
    }

    /// Its PRs are the summary's: each judged against every workout before it, of any run.
    @Test func aRunsRecordsAreItsSummarys() throws {
        try fixture.store.startRun(of: "pillars", on: try day("2026-08-03"))
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(200, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: lift(210, 5)]])
        try done(
            week: 2, session: "upper-strength-heavy-pull", sets: ["overhead-press": [1: lift(150, 5)]])
        try fixture.store.endRun(on: try day("2026-08-20"))
        let model = try model()

        let run = try #require(try years(model).first?.runs.first)
        guard case .loaded(let summary) = model.summary(of: run, recovery: nil).page else { throw Unexpected() }

        #expect(run.records > 0)
        #expect(summary.top.stats.first { $0.label.hasPrefix("PR") }?.parts.first == .number("\(run.records)"))
    }

    /// A run of a program this build lacks is left out (NEEDS BEN: greyed instead); the others stay.
    @Test func aRunOfAProgramThisBuildLacksIsLeftOut() throws {
        try ran("summit", from: "2025-09-07", to: "2025-11-20")
        try ran("pillars", from: "2026-08-02", to: "2026-08-20")

        let years = try years(model(programs: Program.samples.filter { $0.id != "summit" }))

        #expect(years.map { $0.runs.map(\.name) } == [["Pillars"]])
    }

    @Test func aFailedReadIsTheFailureNeverNone() throws {
        try ran("pillars", from: "2026-08-02", to: "2026-08-20")
        let ended = FailingStorage(fixture.store)
        ended.failsEndedRead = true
        let history = FailingStorage(fixture.store)
        history.failsHistoryRead = true

        for storage in [ended, history] {
            guard case .failed = try model(storage).years else { throw Unexpected() }
        }
    }

    /// The summary it opens is that run's.
    @Test func theSummaryOfARunIsThatRunsOwn() throws {
        try ran("summit", from: "2025-09-07", to: "2025-11-20")
        try ran("pillars", from: "2026-08-02", to: "2026-08-20")
        let model = try model()

        let runs = try years(model).flatMap(\.runs)

        #expect(runs.map { model.summary(of: $0, recovery: nil).title } == ["Pillars", "Summit"])
    }
}
