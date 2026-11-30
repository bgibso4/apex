import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// What the buttons of Home's Today card do, and Home's own Resume program above all: the overview's write, from
/// Home. The run is the demo's Pillars, paused on Thursday 2026-08-20.
struct HomeResumeTests {
    private let store: Store
    private let clock = Today("2026-08-20")

    init() throws {
        store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))
    }

    @Test func resumingPutsTodayBackAndChangesTheTopCard() throws {
        let model = home(FailingStorage(store))
        #expect(model.topCard == .paused("pillars"))

        model.primary(of: try today(on: model))

        #expect(model.topCard == .program("pillars"))
        guard case .workout(let card) = try today(on: model) else {
            Issue.record("Home does not show the day's workout after Resume: \(model.program)")
            return
        }
        #expect(card.title == "Upper Strength · Heavy Pull")
        #expect(model.failure == nil)
        #expect(try store.currentRun()?.openPause == nil)
    }

    /// The run is resumed on the day of the tap, which may not be the day Home last read: left open over a
    /// weekend, Home still shows the card it read on Thursday.
    @Test func theRunIsResumedOnTheDayOfTheTap() throws {
        let model = home(FailingStorage(store))
        let shown = try today(on: model)

        clock.iso = "2026-08-25"
        model.primary(of: shown)

        #expect(try store.currentRun()?.pauses.first?.resumedOn == day("2026-08-25"))
    }

    /// Review focus: a write that fails is said and never looks done.
    @Test func aResumeThatFailsIsHeldAndNothingChanges() throws {
        let model = home(FailingStorage(store, failsWrites: true))

        model.primary(of: try today(on: model))

        #expect(model.failure == StorageFailure(reason: "Failed()"))
        #expect(model.failureTitle == "Could not resume Pillars")
        #expect(model.topCard == .paused("pillars"))
        #expect(try store.currentRun()?.openPause != nil)
    }

    /// A paused card still on the screen when the run has ended elsewhere: nothing is written and nothing is said.
    @Test func withNoProgramResumeWritesNothing() throws {
        let model = home(FailingStorage(store, failsWrites: true))
        let stale = try today(on: model)
        try store.endRun(on: try day("2026-08-20"))
        model.refresh()

        model.primary(of: stale)

        #expect(model.failure == nil)
        #expect(model.topCard == .noProgram)
    }

    /// "Log a workout without a program" is not designed yet: it opens nothing and writes nothing.
    @Test func theLineUnderResumeDoesNothingYet() throws {
        let model = home(FailingStorage(store))

        model.secondary(of: try today(on: model))

        #expect(model.topCard == .paused("pillars"))
        #expect(model.path.isEmpty)
    }

    /// Up next's button is the way to Programs.
    @Test func upNextOpensPrograms() throws {
        try store.resumeRun(on: try day("2026-08-20"))
        clock.iso = "2026-10-19"
        let model = home(FailingStorage(store))
        guard case .upNext = try today(on: model) else {
            Issue.record("Home does not show Up next past the run's last week: \(model.program)")
            return
        }

        model.primary(of: try today(on: model))

        #expect(model.path == [.programs])
    }

    /// A rest day's card has no button, and nothing answers one.
    @Test func aRestDayDoesNothing() throws {
        try store.resumeRun(on: try day("2026-08-20"))
        clock.iso = "2026-08-19"
        let app = AppModel(home: home(FailingStorage(store)))
        guard case .rest = try today(on: app.home) else {
            Issue.record("Home does not show a rest day: \(app.home.program)")
            return
        }

        app.home.primary(of: try today(on: app.home))
        app.home.secondary(of: try today(on: app.home))

        #expect(app.selectedTab == .home)
        #expect(app.home.path.isEmpty)
    }

    private func home(_ storage: FailingStorage) -> HomeModel {
        let clock = clock
        return HomeModel(programs: ProgramsModel(programs: Program.samples, storage: storage) { clock.day })
    }

    /// The card in Today's place, as Home shows it now.
    private func today(on model: HomeModel) throws -> TodayCard {
        guard case .loaded(.active(let home)) = model.program else {
            Issue.record("Home does not show an active program: \(model.program)")
            throw NoProgram()
        }
        return home.today
    }

    private struct NoProgram: Error {}

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
