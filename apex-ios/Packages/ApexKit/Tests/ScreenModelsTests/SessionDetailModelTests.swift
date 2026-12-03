import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Session detail's read page and its delete (session-decisions, Locked; the Session Detail Demo), on the real
/// store in memory: the Workout demo's Pillars, Upper Strength · Heavy Pull of week 3 done on Thursday
/// 2026-08-20, with the week before's to beat.
struct SessionDetailModelTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private func done() throws -> UUID { try fixture.finishedSession() }

    private func model(_ id: UUID, recovery: (any RecoverySource)? = nil) -> SessionDetailModel {
        fixture.sessionDetail(id, recovery: recovery)
    }

    private func page(_ model: SessionDetailModel) throws -> SessionDetailPage { try LiveFixture.page(of: model) }

    @Test func theTopCardIsWorkoutCompletesAndTheTitleIsTheDate() throws {
        let page = try page(model(try done()))

        #expect(page.title == "Thu, Aug 20")
        #expect(page.heading.eyebrow == "Pillars · Week 3 · Hypertrophy")
        #expect(page.heading.title == "Upper Strength · Heavy Pull")
        #expect(page.heading.when == "2:00 pm – 3:23 pm")
        #expect(
            page.heading.stats == [
                SummaryStat([.number("1"), .unit(" h "), .number("23"), .unit(" m")], label: "Time"),
                SummaryStat([.number("2")], label: "PRs"),
                SummaryStat([.number("9"), .unit(" / 21")], label: "Sets"),
                SummaryStat([.number("8.5")], label: "Avg RPE"),
            ])
        #expect(page.deleteMessage == "Delete Upper Strength · Heavy Pull on Thu, Aug 20? This can’t be undone.")
    }

    /// Each exercise with a set logged, in the session's order, with its target and its RPE. A PR is the tag on the
    /// set that earned it, and no line on the card (Ben, 2026-12-01).
    @Test func theExercisesAreThoseLoggedWithTheirTargetsRPEsAndPRTags() throws {
        let page = try page(model(try done()))

        #expect(page.exercises.map(\.name) == ["Weighted Pull-up", "Barbell Row", "Copenhagen Plank"])
        let pullUp = page.exercises[0]
        #expect(pullUp.rpe == "9")
        #expect(pullUp.rows.map(\.isRecord) == [true, false, false, false])
        let row = page.exercises[1]
        #expect(row.target == "Target 4 × 8 · RPE 8")
        #expect(row.rows.map(\.isRecord) == [true, false, false, false])
        #expect(page.exercises[2].rpe == "—")
        #expect(page.exercises[2].rows.map(\.isRecord) == [false])
    }

    /// The PRs section after That day is Workout complete's: one row an exercise, in the session's order, each with how
    /// much it beat the record before by (Ben, 2026-12-02): 209 over 203 lb, 45 over 42.5 lb.
    @Test func thePRsAreWorkoutCompletesRows() throws {
        let page = try page(model(try done()))

        // 165 × 8 is an est. 1RM of 209 lb.
        #expect(
            page.heading.records == [
                WorkoutComplete.Row(name: "Weighted Pull-up", kind: "5-rep record", value: "45 lb", gain: "+2.5"),
                WorkoutComplete.Row(name: "Barbell Row", kind: "Est. 1RM PR", value: "209 lb", gain: "+6"),
            ])
    }

    /// 7b: Set, Weight with "lb", Reps; a short set in grey; 8b: a lift with no weight drops the column, and a
    /// time is seconds with "s".
    @Test func theSetRowsFollowTheirColumns() throws {
        let page = try page(model(try done()))

        let row = page.exercises[1]
        #expect(row.loadHeading == "Weight")
        #expect(row.loadUnit == "lb")
        #expect(row.valueHeading == "Reps")
        #expect(row.rows.map(\.load) == ["165", "165", "165", "165"])
        #expect(row.rows.map(\.value) == ["8", "8", "8", "7"])
        #expect(row.rows.map(\.isShort) == [false, false, false, true])
        let plank = page.exercises[2]
        #expect(plank.loadHeading == nil)
        #expect(plank.valueHeading == "Time")
        #expect(plank.valueUnit == "s")
        #expect(plank.target == "Target 3 × 30 s")
        #expect(plank.rows.map(\.value) == ["30"])
    }

    @Test func theProtocolsAreGroupedEachDoneOrNot() throws {
        let page = try page(model(try done()))

        #expect(page.protocols.map(\.label) == ["Warm-up", "Post-workout"])
        #expect(page.protocols[0].items.map(\.isDone) == [true, false, false])
        #expect(page.protocolCount == "1 of 5")
    }

    @Test func thatDayReadsTheRecoverySourceAndIsLeftOutWithNone() throws {
        let id = try done()

        let thatDay = try #require(try page(model(id, recovery: SampleRecovery())).thatDay)
        #expect([thatDay.recovery, thatDay.sleep, thatDay.strain] == ["78%", "84%", "6.2"])
        #expect(try page(model(id)).thatDay == nil)
        #expect(try page(model(id, recovery: FailingRecovery())).thatDay == nil)
    }

    /// A percentage a source reports out of range is held to 0 to 100, as Home's card holds it.
    @Test func thatDayHoldsAPercentToItsRange() throws {
        let id = try done()
        let thatDay = try #require(try page(model(id, recovery: OutOfRangeRecovery())).thatDay)
        #expect([thatDay.recovery, thatDay.sleep] == ["100%", "0%"])
    }

    @Test func aFailedReadIsAFailureNotAnEmptyPage() throws {
        let id = try done()
        let model = SessionDetailModel(
            id: id, storage: FailingStorage(fixture.store, failsReads: true), programs: Program.samples)

        guard case .failed = model.page else {
            Issue.record("expected a failure, got \(model.page)")
            return
        }
    }

    /// Deleted elsewhere (the done card, another page): the next read finds it gone and the page leaves.
    @Test func aWorkoutGoneLeavesThePage() throws {
        let id = try done()
        let model = model(id)
        var left = 0
        model.leave = { left += 1 }

        try fixture.store.deleteWorkout(id)
        model.read()

        #expect(left == 1)
        #expect(model.page == .loaded(nil))
    }

    @Test func deleteAsksThenDeletesAndLeaves() throws {
        let id = try done()
        let model = model(id)
        var left = 0
        model.leave = { left += 1 }

        model.askToDelete()
        #expect(model.isAskingToDelete)
        model.confirmDelete()

        #expect(left == 1)
        #expect(try fixture.store.finishedWorkout(id) == nil)
    }

    @Test func aFailedDeleteIsSaidAndThePageStays() throws {
        let id = try done()
        let model = SessionDetailModel(
            id: id, storage: FailingStorage(fixture.store, failsWrites: true), programs: Program.samples)
        var left = 0
        model.leave = { left += 1 }

        model.confirmDelete()

        #expect(model.failure != nil)
        #expect(left == 0)
        #expect(try fixture.store.finishedWorkout(id) != nil)
    }

    /// The bell marks it stale; it reads again when next shown.
    @Test func theBellReadsItAgainWhenNextShown() throws {
        let id = try done()
        let model = model(id)
        var left = 0
        model.leave = { left += 1 }
        try fixture.store.deleteWorkout(id)

        model.storageChanged()
        #expect(left == 0)
        model.appear()

        #expect(left == 1)
    }
}

/// A recovery source whose percentages are out of range.
private struct OutOfRangeRecovery: RecoverySource {
    var name: String { "Out of range" }
    func recovery(on day: Day, days: Int) -> RecoveryReport? {
        RecoveryReport(days: [.init(day: day, percent: 120)], thirtyDayAverage: nil, sleep: -3, strain: nil)
    }
}

/// A recovery source that cannot be read.
private struct FailingRecovery: RecoverySource {
    struct Failed: Error {}
    var name: String { "Failing" }
    func recovery(on day: Day, days: Int) throws -> RecoveryReport? { throw Failed() }
}
