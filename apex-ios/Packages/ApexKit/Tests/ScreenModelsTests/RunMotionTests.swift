import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// What the Run tab's model says moved, and the rows Recent runs draws while it moves (Motion Explorations turn 7,
/// u3 and u4), on Thursday 2026-08-20 as the demo is, over the demo's twelve runs.
@MainActor struct RunMotionTests {
    private let store: Store
    private let today: Day

    init() throws {
        store = try Store(.inMemory)
        today = try #require(Day(iso: "2026-08-20"))
        for run in LoggedRun.samples(endingOn: today) { try store.saveRun(run) }
    }

    private func model(_ storage: (any AppStorage)? = nil) -> RunModel {
        let model = ProgramsModel(
            programs: Program.samples,
            storage: storage ?? store,
            today: { [today] in today },
            now: { .now },
            zone: { .gmt }
        )
        .runLog()
        model.appear()
        return model
    }

    private func recent(_ model: RunModel) throws -> [RunRow] {
        guard case .loaded(let page)? = model.page else {
            Issue.record("No page: \(String(describing: model.page))")
            throw CancellationError()
        }
        return page.recent
    }

    /// Log a run on `day`, kept.
    private func log(_ model: RunModel, on day: Day) throws {
        model.openLog()
        let form = try #require(model.logging)
        form.day = day
        form.distance = "3.1"
        form.time = "3000"
        form.save()
    }

    private func motion(_ model: RunModel, from old: [RunRow]) throws -> [RecentRunsMotion.Role] {
        RecentRunsMotion(from: old, to: try recent(model), change: model.change).items.map(\.role)
    }

    @Test func aReadIsNoChange() {
        #expect(model().change == nil)
    }

    @Test func aRunKeptOpensAtTheTopAndPushesTheFourthOut() throws {
        let model = model()
        let old = try recent(model)
        try log(model, on: today)

        let kept = try #require(try recent(model).first)
        #expect(model.change == .added(kept.id))
        let items = RecentRunsMotion(from: old, to: try recent(model), change: model.change).items
        #expect(items.map(\.id) == [kept.id] + old.map(\.id))
        #expect(items.map(\.role) == [.arriving, .staying, .staying, .staying, .pushedOut])
    }

    @Test func aRunKeptBetweenTheFourOpensAtItsPlace() throws {
        let model = model()
        let old = try recent(model)
        // The samples' second and third runs are on the 15th and the 7th.
        try log(model, on: today.adding(days: -10))

        #expect(try motion(model, from: old) == [.staying, .staying, .arriving, .staying, .pushedOut])
    }

    @Test func aRunKeptOlderThanTheFourMovesNothing() throws {
        let model = model()
        let old = try recent(model)
        try log(model, on: today.adding(days: -300))

        #expect(model.change != nil)
        #expect(try recent(model) == old)
        #expect(try motion(model, from: old) == [.staying, .staying, .staying, .staying])
    }

    @Test func anEditIsNoChange() throws {
        let model = model()
        let old = try recent(model)
        model.open(old[0].id)
        model.edit()
        try #require(model.logging).note = "Edited."
        try #require(model.logging).save()

        #expect(model.change == nil)
        #expect(try motion(model, from: old).allSatisfy { $0 == .staying })
    }

    @Test func aRunDeletedSlidesOutAndTheFifthComesUp() throws {
        let model = model()
        let old = try recent(model)
        model.open(old[1].id)
        model.delete()

        #expect(model.change == .deleted(old[1].id))
        let new = try recent(model)
        let items = RecentRunsMotion(from: old, to: new, change: model.change).items
        #expect(items.map(\.id) == old.map(\.id) + [new[3].id])
        #expect(items.map(\.role) == [.staying, .deleted, .staying, .staying, .comingUp])
    }

    @Test func aRunDeletedWithNoneUnderTheFourClosesItsGap() throws {
        for run in try store.loggedRuns().dropFirst(3) { try store.deleteRun(run.id) }
        let model = model()
        let old = try recent(model)
        #expect(old.count == 3)
        model.open(old[2].id)
        model.delete()

        #expect(try motion(model, from: old) == [.staying, .staying, .deleted])
    }

    @Test func aReadAfterAWriteIsNoChange() throws {
        let model = model()
        try log(model, on: today)
        model.storageChanged()
        model.appear()

        #expect(model.change == nil)
    }

    @Test func aFailedSaveIsNoChange() throws {
        let model = model(FailingStorage(store, failsWrites: true))
        try log(model, on: today)

        #expect(model.logging != nil)
        #expect(model.change == nil)
    }
}
