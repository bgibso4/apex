import Core
import Foundation
import ScreenModels
import Store
import Testing
import Training

/// The Accessories sheet of Ben's own Pillars, where Weighted Pull-up is an accessory: its row writes the load last
/// lifted as added weight, as the overview writes a main lift's (Ben, 2026-12-05, issue 375). Against the real
/// store in memory: the run from Monday 2026-08-03, seen on Thursday 2026-08-20.
@MainActor struct AccessoriesPlanAddedLoadTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
    }

    @Test func aLoadAddedToTheBodyIsSigned() throws {
        let start = fixture.clock.now.addingTimeInterval(-7 * 86_400)
        try fixture.store.startWorkout(week: 2, sessionID: "upper-strength-heavy-pull", at: start, in: .gmt)
        let set = SetValues(pounds: 45, reps: 8)
        for number in 1...3 {
            try fixture.store.logSet(exerciseID: "weighted-pull-up", number: number, values: set, at: start, in: .gmt)
        }
        try fixture.store.finishWorkout(at: start.addingTimeInterval(3600))

        let row = try #require(try accessories().rows.first { $0.id == "weighted-pull-up" })

        #expect(row.line == "This week 3×8 · +45 lb")
    }

    private func accessories() throws -> AccessoriesPlan {
        let today = fixture.today
        let clock = fixture.clock
        let home = HomeModel(
            programs: ProgramsModel(
                programs: Program.builtIn,
                storage: fixture.store,
                today: { today.day },
                now: { clock.now },
                zone: { .gmt }
            ))
        home.openOverview()
        guard case .overview(let overview) = home.path.last else { throw NoSheet() }
        overview.content.openAccessories()
        guard case .accessories(let plan) = overview.content.sheet else { throw NoSheet() }
        return plan
    }

    private struct NoSheet: Error {}
}
