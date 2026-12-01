import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The skip sheet (issue 152, item 6; APEX README, "Workout session, skip sheet"; the live demo's Jump to · Skip
/// sheet): Finish workout with exercises not logged opens it, a row each with its reason pill, the demo's "Use
/// <reason> for the rest", Finish workout and Keep going. Against the real store in memory (`LiveFixture`: the
/// Workout demo's Pillars, on Thursday 2026-08-20, six exercises).
struct LiveWorkoutSkipSheetTests {
    private let fixture: LiveFixture
    private var store: Store { fixture.store }

    init() throws {
        fixture = try LiveFixture()
    }

    /// Today's workout with Weighted Pull-up's first set logged, and Finish workout tapped.
    private func asking() throws -> (AppModel, LiveWorkoutModel) {
        let (app, live) = try fixture.started()
        try logFirstSets(["weighted-pull-up"])
        live.askToFinish()
        return (app, live)
    }

    /// The first set of each of `ids` logged.
    private func logFirstSets(_ ids: [String]) throws {
        for id in ids {
            let values = SetValues(pounds: 50, reps: 5, seconds: 30)
            try store.logSet(exerciseID: id, number: 1, values: values, at: fixture.clock.now, in: .gmt)
        }
    }

    private func reasons(_ live: LiveWorkoutModel) -> [String: SkipReason?] {
        Dictionary(uniqueKeysWithValues: live.skipSheet.rows.map { ($0.name, $0.reason) })
    }

    /// The demo's sheet: the count as the title, a row for each exercise with nothing logged, in the session's
    /// order, each with Add reason.
    @Test func finishWithExercisesNotLoggedOpensTheSheet() throws {
        let (_, live) = try asking()

        #expect(live.isSkipping)
        #expect(live.skipSheet.title == "5 exercises not logged")
        #expect(
            live.skipSheet.rows.map(\.name) == [
                "Barbell Row", "Overhead Press", "Plyo Push-up", "Copenhagen Plank", "Hammer Curl",
            ])
        #expect(live.skipSheet.rows.allSatisfy { $0.reason == nil && $0.pill == "Add reason" })
        #expect(live.skipSheet.offer == nil)
    }

    @Test func oneLeftIsOneExercise() throws {
        let (_, live) = try fixture.started()
        try logFirstSets(["weighted-pull-up", "barbell-row", "overhead-press", "plyo-push-up", "copenhagen-plank"])
        live.askToFinish()
        #expect(live.skipSheet.title == "1 exercise not logged")
    }

    /// Every exercise started: Finish workout finishes, with no sheet.
    @Test func withEveryExerciseStartedFinishAsksNothing() throws {
        let (app, live) = try fixture.started()
        try logFirstSets([
            "weighted-pull-up", "barbell-row", "overhead-press", "plyo-push-up", "copenhagen-plank", "hammer-curl",
        ])
        live.askToFinish()
        #expect(!live.isSkipping)
        #expect(app.workout.live == nil)
        #expect(try store.finishedWorkouts().count == 1)
    }

    /// A reason picked is kept as it is picked, and the pill says it; picked again, it is cleared.
    @Test func aReasonIsKeptAndPickedAgainIsCleared() throws {
        let (_, live) = try asking()

        live.skip("barbell-row", because: .machineBusy)
        #expect(reasons(live)["Barbell Row"] == .machineBusy)
        #expect(live.skipSheet.rows.first?.pill == "Machine busy")
        #expect(try store.openWorkout()?.skipReasons == ["barbell-row": .machineBusy])

        live.skip("barbell-row", because: .itHurt)
        #expect(reasons(live)["Barbell Row"] == .itHurt)

        live.skip("barbell-row", because: .itHurt)
        #expect(reasons(live)["Barbell Row"] == .some(nil))
        #expect(try store.openWorkout()?.skipReasons == [:])
    }

    /// The demo's link: the reason picked last, for every row without one, once one row has a reason.
    @Test func theLastReasonCanBeUsedForTheRest() throws {
        let (_, live) = try asking()

        live.skip("overhead-press", because: .ranOutOfTime)
        #expect(live.skipSheet.offer == "Use Ran out of time for the rest")

        live.useLastReasonForTheRest()
        #expect(live.skipSheet.rows.allSatisfy { $0.reason == .ranOutOfTime })
        #expect(live.skipSheet.offer == nil)
        #expect(try store.openWorkout()?.skipReasons.count == 5)
    }

    /// Two rows, one with a reason: "for both", as the demo says it.
    @Test func withTwoRowsTheLinkSaysBoth() throws {
        let (_, live) = try fixture.started()
        try logFirstSets(["weighted-pull-up", "barbell-row", "overhead-press", "plyo-push-up"])
        live.askToFinish()
        live.skip("hammer-curl", because: .noEquipment)
        #expect(live.skipSheet.offer == "Use No equipment for both")
    }

    /// The only reason cleared: no row has one, and the link goes.
    @Test func withNoReasonLeftThereIsNoLink() throws {
        let (_, live) = try asking()
        live.skip("barbell-row", because: .machineBusy)
        live.skip("barbell-row", because: .machineBusy)
        #expect(live.skipSheet.offer == nil)
    }

    /// Keep going closes the sheet and finishes nothing; the reasons stay.
    @Test func keepGoingClosesTheSheet() throws {
        let (app, live) = try asking()
        live.skip("barbell-row", because: .machineBusy)

        live.keepGoing()

        #expect(!live.isSkipping)
        #expect(app.workout.live != nil)
        #expect(try store.openWorkout()?.skipReasons == ["barbell-row": .machineBusy])
    }

    /// Finish workout on the sheet: the workout ends, and Workout complete's Skipped says each reason given.
    @Test func finishingRecordsThemAsSkipped() throws {
        let (app, live) = try asking()
        live.skip("barbell-row", because: .machineBusy)

        live.confirmFinish()

        #expect(app.workout.live == nil)
        #expect(try store.finishedWorkouts().count == 1)
        #expect(
            app.workout.complete?.skipped == [
                WorkoutComplete.Skipped(name: "Barbell Row", reason: "Machine busy"),
                WorkoutComplete.Skipped(name: "Overhead Press", reason: nil),
                WorkoutComplete.Skipped(name: "Plyo Push-up", reason: nil),
                WorkoutComplete.Skipped(name: "Copenhagen Plank", reason: nil),
                WorkoutComplete.Skipped(name: "Hammer Curl", reason: nil),
            ])
    }

    /// A reason that could not be kept is said, and the pill stays as it was.
    @Test func aFailedWriteIsSaid() throws {
        let failing = FailingStorage(store)
        let (_, live) = try fixture.started(failing)
        live.askToFinish()
        failing.failsWrites = true

        live.skip("barbell-row", because: .itHurt)

        #expect(live.failureTitle == "Could not keep the reason")
        #expect(live.skipSheet.rows.first?.reason == nil)
    }

    /// The demo's `onTap`: a reason cleared leaves the reason picked last as it was.
    @Test func clearingARowKeepsTheReasonPickedLast() throws {
        let (_, live) = try asking()
        live.skip("barbell-row", because: .machineBusy)
        live.skip("overhead-press", because: .itHurt)
        live.skip("overhead-press", because: .itHurt)
        #expect(live.skipSheet.offer == "Use It hurt for the rest")
    }

    /// The link fills only the rows without a reason: one given another reason keeps it.
    @Test func theLinkLeavesAReasonGivenAlone() throws {
        let (_, live) = try asking()
        live.skip("barbell-row", because: .machineBusy)
        live.skip("overhead-press", because: .itHurt)

        live.useLastReasonForTheRest()

        #expect(reasons(live)["Barbell Row"] == .machineBusy)
        #expect(reasons(live)["Hammer Curl"] == .itHurt)
    }

    /// A finish that could not be written leaves the sheet open, where its alert says so (the review of #172).
    @Test func aFailedFinishKeepsTheSheetOpen() throws {
        let failing = FailingStorage(store)
        let (app, live) = try fixture.started(failing)
        live.askToFinish()
        failing.failsWrites = true

        live.confirmFinish()

        #expect(live.isSkipping)
        #expect(live.failureTitle == "Could not finish the workout")
        #expect(app.workout.live != nil)
    }
}
