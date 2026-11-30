import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Home's own Resume program, on the paused card in Today's place: the overview's write, from Home. The run is the
/// demo's Pillars, paused on Thursday 2026-08-20.
struct HomeResumeTests {
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))
    }

    @Test func resumingPutsTodayBackAndChangesTheTopCard() throws {
        let model = try home(FailingStorage(store))
        #expect(model.topCard == .paused("pillars"))

        model.resume()

        #expect(model.topCard == .program("pillars"))
        guard case .loaded(.active(let home)) = model.program, case .workout(let card) = home.today else {
            Issue.record("Home does not show the day's workout after Resume: \(model.program)")
            return
        }
        #expect(card.title == "Upper Strength · Heavy Pull")
        #expect(home.card.tag == "Week 3 of 11")
        #expect(model.failure == nil)
        #expect(try store.currentRun()?.openPause == nil)
    }

    /// Review focus: a write that fails is said and never looks done.
    @Test func aResumeThatFailsIsHeldAndNothingChanges() throws {
        let model = try home(FailingStorage(store, failsWrites: true))

        model.resume()

        #expect(model.failure == StorageFailure(reason: "Failed()"))
        #expect(model.failureTitle == "Could not resume Pillars")
        #expect(model.topCard == .paused("pillars"))
        #expect(try store.currentRun()?.openPause != nil)
    }

    /// With no program active there is nothing to resume, and nothing is said.
    @Test func withNoProgramResumeDoesNothing() throws {
        try store.endRun(on: try day("2026-08-20"))
        let model = try home(FailingStorage(store, failsWrites: true))

        model.resume()

        #expect(model.failure == nil)
        #expect(model.topCard == .noProgram)
    }

    private func home(_ storage: FailingStorage) throws -> HomeModel {
        let today = try day("2026-08-20")
        return HomeModel(programs: ProgramsModel(programs: Program.samples, storage: storage) { today })
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
