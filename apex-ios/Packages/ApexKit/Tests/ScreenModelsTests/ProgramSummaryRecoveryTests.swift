import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The Program summary's Recovery card as Home opens it (plan 2026-12-02-program-summary, 15c): read from Home's
/// recovery source over the run's blocks, on the sample Pillars run from Monday 2026-08-03.
struct ProgramSummaryRecoveryTests: SummaryTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        fixture.today.iso = "2026-10-19"
    }

    /// A finished run has a row for each of its blocks, in the program's order, with the source's numbers.
    @Test func aFinishedRunHasARowPerBlock() throws {
        let home = home(recovery: SampleRecovery())
        _ = try summary(on: home)

        let recovery = try #require(try model(on: home).recovery)

        #expect(recovery.blocks.map(\.name) == ["Hypertrophy", "Strength", "Peak"])
        #expect(recovery.sleep == "84%")
        #expect(recovery.strain == "6.2")
        #expect(recovery.blocks.allSatisfy { $0.sleep == 84 && $0.strain == "6.2" })
    }

    /// A run ended in its first block has that block's row alone, read to the day it ended.
    @Test func anEndedRunStopsAtItsLastDay() throws {
        fixture.today.iso = "2026-08-20"
        try fixture.store.endRun(on: fixture.today.day)
        let home = home(recovery: Within(first: "2026-08-03", last: "2026-08-20"))
        _ = try summary(on: home)

        let recovery = try #require(try model(on: home).recovery)

        #expect(recovery.blocks.map(\.name) == ["Hypertrophy"])
    }

    /// A source that fails leaves the card out and the page as it was: context from outside the app never takes
    /// the report away (AGENTS.md, "Data").
    @Test func aFailedSourceLeavesTheCardOut() throws {
        let home = home(recovery: Failing())

        _ = try summary(on: home)

        #expect(try model(on: home).recovery == nil)
    }

    /// With no source there is no card.
    @Test func noSourceNoCard() throws {
        let home = home()

        _ = try summary(on: home)

        #expect(try model(on: home).recovery == nil)
    }

    private func model(on home: HomeModel) throws -> ProgramSummaryModel {
        guard case .summary(let model) = home.path.last else { throw Unreadable() }
        return model
    }

    private struct Unreadable: Error {}

    private struct Failing: RecoverySource {
        let name = "Failing"
        func recovery(on day: Day, days: Int) throws -> RecoveryReport? { throw Unreadable() }
    }

    /// The sample between `first` and `last`, and a failure for any day outside them: asked for one, the card
    /// goes.
    private struct Within: RecoverySource {
        let first: String
        let last: String
        let name = "Within"
        func recovery(on day: Day, days: Int) throws -> RecoveryReport? {
            guard day.iso >= first, day.iso <= last else { throw Unreadable() }
            return SampleRecovery().recovery(on: day, days: days)
        }
    }
}
