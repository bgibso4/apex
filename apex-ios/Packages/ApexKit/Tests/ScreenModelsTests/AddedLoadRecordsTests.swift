import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// A weighted pull-up's records away from its workout are signed, "+53" (Ben, 2026-12-05, issue 375): Progress's
/// lift tile and Recent PRs, as the demo's "8-rep record · Nov 4 · +45 lb", and Exercise detail's Now, Best, a
/// session's est. 1RM and its rep records. Its set lines stay plain, as set rows do. The sample Pillars from Monday
/// 2026-08-03, where the pull-up is a main lift, seen on Thursday 2026-08-13: 35 × 5, then 45 × 5.
struct AddedLoadRecordsTests: ProgressTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
        let pull = "upper-strength-heavy-pull"
        for (week, iso, pounds) in [(1, "2026-08-06", 35.0), (2, "2026-08-13", 45.0)] {
            fixture.clock.now = try #require(ISO8601DateFormatter().date(from: "\(iso)T12:00:00Z"))
            try done(week: week, session: pull, sets: ["weighted-pull-up": [1: lift(pounds, 5)]])
        }
        fixture.today.iso = "2026-08-13"
    }

    @Test func progressSignsItsTileAndItsRecentRecord() throws {
        let page = try page(model())
        let tile = try #require(page.lifts.first { $0.exercise.id == "weighted-pull-up" })

        // 45 × 5: 45 × 35 ÷ 30, 52.5, to the whole pound.
        #expect(page.records.map(\.value) == ["+53 lb"])
        #expect(tile.value.hasPrefix("+"))
    }

    @Test func exerciseDetailSignsItsRecordsButNotItsSets() throws {
        let model = home().programs.exerciseDetail(of: .weightedPullUp)
        guard case .loaded(let page) = model.page else { throw NoPage(page: "\(model.page)") }
        let tile = try #require(try self.page(self.model()).lifts.first { $0.exercise.id == "weighted-pull-up" })

        #expect(page.now == tile.value)
        #expect(page.best == "+53 · Aug 13")
        #expect(page.sessions.map { $0.number(isMainLift: true) } == ["+53", "+41"])
        #expect(page.sessions.first?.setsLine == "1 × 5 · 45 lb")
        #expect(page.records.standing.map(\.weightText) == ["+45"])
    }
}
