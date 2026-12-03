import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Workout complete (APEX README, "Workout complete"; workout-notes, "Workout complete"): Finish workout lands on it
/// in the Workout tab, with the earned card's numbers and the PRs; Done takes the tab back to today. It is held in
/// memory, never stored.
struct WorkoutCompleteTests {
    private struct NoWorkout: Error {}

    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    /// Barbell Row last week at 160 × 8 and Weighted Pull-up at 42.5 × 8: today's 165 × 8 and 45 × 5 beat them.
    private func startedAfterLastWeek() throws -> (AppModel, LiveWorkoutModel) {
        let row = SetValues(pounds: 160, reps: 8)
        let pullUp = SetValues(pounds: 42.5, reps: 8)
        try fixture.lastWeek([
            "barbell-row": [1: row, 2: row, 3: row, 4: row], "weighted-pull-up": [1: pullUp],
        ])
        return try fixture.started()
    }

    private func log(_ id: String, _ number: Int, _ values: SetValues) throws {
        try fixture.store.logSet(exerciseID: id, number: number, values: values, at: fixture.clock.now, in: .gmt)
    }

    /// The live demo's Workout complete, with what this workout did.
    @Test func finishLandsOnWorkoutComplete() throws {
        let (app, live) = try startedAfterLastWeek()
        // Both finished, so both ratings count (the demo's `rps`).
        for number in 1...4 {
            try log("weighted-pull-up", number, SetValues(pounds: 45, reps: 5))
            try log("barbell-row", number, SetValues(pounds: 165, reps: 8))
        }
        try fixture.store.rate(exerciseID: "barbell-row", rpe: 8)
        try fixture.store.rate(exerciseID: "weighted-pull-up", rpe: 9)
        fixture.clock.now = fixture.clock.now.addingTimeInterval(83 * 60)

        live.confirmFinish()

        #expect(app.workout.live == nil)
        let complete = try #require(app.workout.complete)
        #expect(complete.eyebrow == "Pillars · Week 3 · Hypertrophy")
        #expect(complete.title == "Upper Strength · Heavy Pull")
        #expect(complete.when == "2:00 pm – 3:23 pm")
        #expect(
            complete.stats == [
                SummaryStat(
                    [.number("1"), .unit(" h "), .number("23"), .unit(" m")], label: "Time"),
                SummaryStat([.number("2")], label: "PRs"),
                SummaryStat([.number("8"), .unit(" / 21")], label: "Sets"),
                SummaryStat([.number("8.5")], label: "Avg RPE"),
            ])
        #expect(
            complete.records == [
                WorkoutComplete.Row(name: "Weighted Pull-up", kind: "5-rep record", value: "45 lb", gain: "+2.5"),
                WorkoutComplete.Row(name: "Barbell Row", kind: "Est. 1RM PR", value: "209 lb", gain: "+6"),
            ])
    }

    /// Under an hour the demo writes "45 min"; with nothing rated, Avg RPE is not known; a first time has no PRs.
    @Test func aShortWorkoutWithNothingRated() throws {
        let (app, live) = try fixture.started()
        try log("barbell-row", 1, SetValues(pounds: 165, reps: 8))
        fixture.clock.now = fixture.clock.now.addingTimeInterval(45 * 60)

        live.confirmFinish()

        let complete = try #require(app.workout.complete)
        #expect(complete.stats.first == SummaryStat([.number("45"), .unit(" min")], label: "Time"))
        #expect(complete.stats.last == SummaryStat([.number("—")], label: "Avg RPE"))
        #expect(complete.records.isEmpty)
    }

    /// A rep record's weight as entered, never rounded, and its gain over the record it beat (42.5 lb for 3 reps or
    /// more), as entered too.
    @Test func aRepRecordSaysItsWeightAsEntered() throws {
        let (app, live) = try startedAfterLastWeek()
        try log("weighted-pull-up", 1, SetValues(pounds: 47.5, reps: 3))

        live.confirmFinish()

        #expect(
            app.workout.complete?.records
                == [WorkoutComplete.Row(name: "Weighted Pull-up", kind: "3-rep record", value: "47.5 lb", gain: "+5")])
    }

    /// An est. 1RM PR under a pound is no "+0": 175 × 5 (204.2 lb) beats 180 × 4 (204.0 lb), both written 204 lb.
    @Test func aGainUnderAPoundSaysSo() throws {
        try fixture.lastWeek(["barbell-row": [1: SetValues(pounds: 180, reps: 4)]])
        let (app, live) = try fixture.started()
        try log("barbell-row", 1, SetValues(pounds: 175, reps: 5))

        live.confirmFinish()

        #expect(
            app.workout.complete?.records
                == [WorkoutComplete.Row(name: "Barbell Row", kind: "Est. 1RM PR", value: "204 lb", gain: "+<1")])
    }

    /// Done saves nothing and returns to the Workout tab, on today, which shows the session done.
    @Test func doneReturnsToTodayDone() throws {
        let (app, live) = try fixture.started()
        guard case .loaded(let before) = app.workout.content, case .week(let week) = before.body else {
            throw NoWorkout()
        }
        app.workout.pick(try #require(week.strip.first { $0.day != fixture.today.day }).day)
        live.confirmFinish()

        app.workout.done()

        #expect(app.workout.complete == nil)
        guard case .loaded(let after) = app.workout.content, case .week(let tab) = after.body else {
            throw NoWorkout()
        }
        #expect(tab.picked == fixture.today.day)
        #expect(tab.strip.first { $0.day == fixture.today.day }?.mark == .done)
    }

    /// Home's Start Workout and Preview session put the tab on today, past a Workout complete still showing.
    @Test func homesButtonsLeaveIt() throws {
        let (app, live) = try fixture.started()
        live.confirmFinish()

        app.workout.showToday()

        #expect(app.workout.complete == nil)
    }

    /// The done card's length is Workout complete's Time: rounded, never cut (83 min 40 s is 1 h 24 m).
    @Test func theDoneCardSaysTheSameTime() throws {
        let (app, live) = try fixture.started()
        fixture.clock.now = fixture.clock.now.addingTimeInterval(83 * 60 + 40)
        live.confirmFinish()
        app.workout.done()

        guard case .loaded(let content) = app.workout.content, case .week(let week) = content.body,
            case .done(let card) = week.card
        else { throw NoWorkout() }
        #expect(card.line?.hasSuffix("1 h 24 m") == true)
    }

    /// Discard lands on the tab at rest, with no summary.
    @Test func discardHasNoWorkoutComplete() throws {
        let (app, live) = try fixture.started()

        live.confirmDiscard()

        #expect(app.workout.live == nil)
        #expect(app.workout.complete == nil)
    }
}
