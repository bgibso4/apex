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

    /// Barbell Row last week at 160 × 8 and Weighted Pull-up at 42.5 × 8; today's 165 × 8 beats the row's est.
    /// 1RM and 45 × 5 the pull-up's 5-rep record. A short last set of the row (7 of 8), both rated, one
    /// warm-up protocol ticked. 1 h 23 m.
    private func done() throws -> UUID {
        let row = SetValues(pounds: 160, reps: 8)
        try fixture.lastWeek([
            "barbell-row": [1: row, 2: row, 3: row, 4: row], "weighted-pull-up": [1: SetValues(pounds: 42.5, reps: 8)],
        ])
        let store = fixture.store
        let start = fixture.clock.now
        try store.startWorkout(week: 3, sessionID: "upper-strength-heavy-pull", at: start, in: .gmt)
        try store.tick(ProtocolTick(.warmUp, "Jump Rope"), at: start, in: .gmt)
        for number in 1...4 {
            try log("weighted-pull-up", number, SetValues(pounds: 45, reps: 5), at: start)
            try log("barbell-row", number, SetValues(pounds: 165, reps: number == 4 ? 7 : 8), at: start)
        }
        try log("copenhagen-plank", 1, SetValues(seconds: 30), at: start)
        try store.rate(exerciseID: "weighted-pull-up", rpe: 9)
        try store.rate(exerciseID: "barbell-row", rpe: 8)
        let id = try #require(try store.openWorkout()?.id)
        try store.finishWorkout(at: start.addingTimeInterval(83 * 60))
        return id
    }

    private func log(_ id: String, _ number: Int, _ values: SetValues, at moment: Date) throws {
        try fixture.store.logSet(exerciseID: id, number: number, values: values, at: moment, in: .gmt)
    }

    private func model(_ id: UUID, recovery: (any RecoverySource)? = nil) -> SessionDetailModel {
        SessionDetailModel(id: id, storage: fixture.store, recovery: recovery, programs: Program.samples)
    }

    private func page(_ model: SessionDetailModel) throws -> SessionDetailPage {
        guard case .loaded(let page) = model.page else { throw Failed() }
        return try #require(page)
    }

    private struct Failed: Error {}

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

    /// Each exercise with a set logged, in the session's order, with its target, its RPE and its PR line.
    @Test func theExercisesAreThoseLoggedWithTheirTargetsRPEsAndPRs() throws {
        let page = try page(model(try done()))

        #expect(page.exercises.map(\.name) == ["Weighted Pull-up", "Barbell Row", "Copenhagen Plank"])
        let pullUp = page.exercises[0]
        #expect(pullUp.rpe == "9")
        #expect(pullUp.record == "5-rep record · 45 lb")
        let row = page.exercises[1]
        #expect(row.target == "Target 4 × 8 · RPE 8")
        // 165 × 8 is 209 lb; 160 × 8 was 202.7, 203.
        #expect(row.record == "Est. 1RM 209 lb · +6")
        #expect(page.exercises[2].rpe == "—")
        #expect(page.exercises[2].record == nil)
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

    // MARK: Edit session (9b)

    private func editing(_ id: UUID) throws -> SessionDetailModel {
        let model = model(id)
        model.startEditing()
        _ = try #require(model.draft)
        return model
    }

    @Test func editingStartsUnchangedAndASaveWithNoChangeWritesNothing() throws {
        let id = try done()
        let model = try editing(id)
        let before = try fixture.store.finishedWorkout(id)

        #expect(model.draft?.isChanged == false)
        #expect(model.draft?.ends == "Ends 3:23 pm")
        #expect(model.draft?.duration == "1 h 23 m")
        #expect(model.draft?.sets(of: "barbell-row").map(\.reps) == [8, 8, 8, 7])
        model.save()

        #expect(try fixture.store.finishedWorkout(id) == before)
    }

    /// Review focus: an edit that lowers a set below its PR takes the PR away once saved.
    @Test func loweringTheRecordSetTakesThePRAway() throws {
        let model = try editing(try done())
        for number in 1...4 {
            model.draft?.change("weighted-pull-up", set: number, to: SetValues(pounds: 40, reps: 5))
        }
        #expect(model.draft?.isChanged == true)

        model.save()

        let page = try page(model)
        #expect(model.draft == nil)
        #expect(page.exercises[0].record == nil)
        #expect(page.heading.stats[1] == SummaryStat([.number("1")], label: "PRs"))
    }

    /// Review focus: a start moved before the workout it beat judges its PRs in the new order: nothing before it,
    /// so none.
    @Test func movingTheStartBeforeAnotherWorkoutJudgesPRsInTheNewOrder() throws {
        let model = try editing(try done())
        model.draft?.startedAt.addTimeInterval(-8 * 86_400)

        model.save()

        let page = try page(model)
        #expect(page.title == "Wed, Aug 12")
        #expect(page.heading.stats[1] == SummaryStat([.number("0")], label: "PRs"))
    }

    /// Review focus: Duration is minutes from the start, at least 1, so the end is never before the start.
    @Test func durationIsAtLeastAMinute() throws {
        let model = try editing(try done())
        model.draft?.durationMinutes = -5

        #expect(model.draft?.durationMinutes == 1)
        let edit = try #require(model.draft?.edit)
        #expect(edit.finishedAt.timeIntervalSince(edit.startedAt) == 60)
    }

    /// Add set copies the last; it is logged at the workout's end and drawn as a row past the plan.
    @Test func aSetAddedCopiesTheLastAndIsARowOnceSaved() throws {
        let model = try editing(try done())
        model.draft?.addSet(to: "barbell-row")
        #expect(model.draft?.sets(of: "barbell-row").count == 5)
        #expect(model.draft?.sets(of: "barbell-row").last == SetValues(pounds: 165, reps: 7))

        model.save()

        #expect(try page(model).exercises[1].rows.map(\.number) == [1, 2, 3, 4, 5])
    }

    /// Removing a set moves the later ones up; removing every set of an exercise removes its card; undoing every
    /// change leaves nothing changed.
    @Test func removingSetsAndExercisesAndUndoing() throws {
        let model = try editing(try done())
        model.draft?.removeSet(of: "barbell-row", number: 2)
        #expect(model.draft?.sets(of: "barbell-row").map(\.reps) == [8, 8, 7])
        model.draft?.removeSet(of: "copenhagen-plank", number: 1)
        model.draft?.removeExercise("weighted-pull-up")

        model.save()

        #expect(try page(model).exercises.map(\.name) == ["Barbell Row"])

        model.startEditing()
        model.draft?.addSet(to: "barbell-row")
        model.draft?.rate("barbell-row", 9)
        model.draft?.toggle(ProtocolTick(.warmUp, "Jump Rope"))
        #expect(model.draft?.isChanged == true)
        model.draft?.removeSet(of: "barbell-row", number: 4)
        model.draft?.rate("barbell-row", 8)
        model.draft?.toggle(ProtocolTick(.warmUp, "Jump Rope"))
        #expect(model.draft?.isChanged == false)
    }

    @Test func closeAsksOnlyWithChangesAndDiscardWritesNothing() throws {
        let id = try done()
        let model = try editing(id)
        model.close()
        #expect(model.draft == nil)
        #expect(!model.isAskingToDiscard)

        model.startEditing()
        model.draft?.rate("barbell-row", 10)
        model.close()
        #expect(model.isAskingToDiscard)
        model.discard()

        #expect(model.draft == nil)
        #expect(try fixture.store.finishedWorkout(id)?.record.ratings["barbell-row"] == 8)
    }

    @Test func aFailedSaveIsSaidAndTheFormStays() throws {
        let id = try done()
        let model = SessionDetailModel(
            id: id, storage: FailingStorage(fixture.store, failsWrites: true), programs: Program.samples)
        model.startEditing()
        model.draft?.rate("barbell-row", 10)

        model.save()

        #expect(model.failure != nil)
        #expect(model.draft?.isChanged == true)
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

/// A recovery source that cannot be read.
private struct FailingRecovery: RecoverySource {
    struct Failed: Error {}
    var name: String { "Failing" }
    func recovery(on day: Day, days: Int) throws -> RecoveryReport? { throw Failed() }
}
