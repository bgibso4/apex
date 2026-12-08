import Foundation
import ScreenModels
import Testing
import Training

/// Timed sets in the live workout (APEX README, "Workout session, timed sets", "time editor"; workout-notes, "Timed
/// sets"): ▶ starts the next set, ■ logs the time done, a set time logs itself at zero, a running set survives a
/// kill, and a time is corrected in the time editor. On the Workout demo's Pillars with the live demo's Suitcase
/// Carry (3 × 0:45, weighted), and its superset's Copenhagen Plank (3 × 0:30).
struct LiveWorkoutTimedSetTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture.withCarry()
    }

    /// The carry with 70 lb in every set: what the demo's card holds.
    private func weighed() throws -> (AppModel, LiveWorkoutModel) {
        let started = try fixture.started()
        try fixture.store.saveSets(
            exerciseID: "suitcase-carry",
            [
                1: SetValues(pounds: 70, seconds: 45), 2: SetValues(pounds: 70, seconds: 45),
                3: SetValues(pounds: 70, seconds: 45),
            ])
        return started
    }

    private func card(_ id: String, in live: LiveWorkoutModel) throws -> ExerciseCard {
        try #require(live.cards.first { $0.card.id == id }?.card)
    }

    private func after(_ seconds: TimeInterval) {
        fixture.clock.now.addTimeInterval(seconds)
    }

    @Test func aTimedCardIsClockedAndEditsItsTimes() throws {
        let (_, live) = try weighed()
        let card = try card("suitcase-carry", in: live)

        #expect(card.isClocked)
        #expect(card.editsSets)
        #expect(card.loadHeading == "Weight")
        #expect(card.valueHeading == "Time")
        #expect(card.rows.map(\.value) == ["0:45", "0:45", "0:45"])
        #expect(try self.card("barbell-row", in: live).isClocked == false)
    }

    /// A set time is in the target, ahead of the cap: its rows hold no time until run, so the target says how many
    /// and how long (the live demo's "3 × 0:45 · RPE ≤ 8" and "3 × 0:30 · RPE ≤ 7"; the sample's plank is work with
    /// no cap). Sets of reps show theirs in their rows, so their target is the cap alone (the demo's "RPE ≤ 8").
    @Test func aSetTimeIsInTheTargetAndRepsAreNot() throws {
        let (_, live) = try weighed()

        #expect(try card("suitcase-carry", in: live).target == "3 × 0:45 · RPE ≤ 8")
        #expect(try card("copenhagen-plank", in: live).target == "3 × 0:30")
        #expect(try card("barbell-row", in: live).target == "RPE ≤ 8")
    }

    /// ▶ on the next set starts it: stored, the row running, the selection tap played (Ben's pick).
    @Test func playStartsTheNextSet() throws {
        let (_, live) = try weighed()
        live.tick("suitcase-carry", set: 1)

        #expect(
            live.record.timer == WorkoutTimer(exerciseID: "suitcase-carry", number: 1, startedAt: fixture.clock.now))
        #expect(try card("suitcase-carry", in: live).rows.map(\.look) == [.running, .available, .available])
        #expect(live.felt?.tap == .selection)
        #expect(try fixture.store.openWorkout()?.timer != nil)
    }

    /// The clock at the card's right counts the set down, unlabelled; the rest after it is labelled Rest.
    @Test func theCardsClockCountsTheSetDownThenTheRest() throws {
        let (_, live) = try weighed()
        live.tick("suitcase-carry", set: 1)
        after(13)

        #expect(live.clock(of: "suitcase-carry", at: live.moment) == CardClock(label: nil, time: "0:32", isRest: false))
        live.tick("suitcase-carry", set: 1)
        #expect(
            live.clock(of: "suitcase-carry", at: live.moment) == CardClock(label: "Rest", time: "2:00", isRest: true))
    }

    /// ■ logs the whole seconds done, starts the rest and stops the clock.
    @Test func stopLogsTheTimeDone() throws {
        let (_, live) = try weighed()
        live.tick("suitcase-carry", set: 1)
        after(38)
        live.tick("suitcase-carry", set: 1)

        let set = try #require(live.record.sets.first { $0.exerciseID == "suitcase-carry" && $0.number == 1 })
        #expect(set.values == SetValues(pounds: 70, seconds: 38))
        #expect(set.loggedAt == fixture.clock.now)
        #expect(live.record.timer == nil)
        #expect(live.workout.rest(at: live.moment) != nil)
        #expect(try card("suitcase-carry", in: live).rows.map(\.look) == [.logged, .next, .available])
    }

    /// A set time runs out by itself: logged with its set time, at the moment it ran out, whenever it is noticed.
    @Test func aSetTimeLogsItselfAtZero() throws {
        let (_, live) = try weighed()
        let started = fixture.clock.now
        live.tick("suitcase-carry", set: 1)
        after(30)
        #expect(live.timerRanOut(at: live.moment) == false)
        live.settleTimer()
        #expect(live.record.timer != nil)

        after(70)
        #expect(live.timerRanOut(at: live.moment))
        live.settleTimer()
        let set = try #require(live.record.sets.first { $0.exerciseID == "suitcase-carry" && $0.number == 1 })
        #expect(set.values.seconds == 45)
        #expect(set.loggedAt == started.addingTimeInterval(45))
        #expect(live.record.timer == nil)
        #expect(live.felt?.tap == .selection)
    }

    /// Killed while a set runs: the next launch reads it running, and run out at its moment once its time has
    /// passed (decision 4B).
    @Test func aRunningSetSurvivesAKill() throws {
        let (_, live) = try weighed()
        let started = fixture.clock.now
        live.tick("suitcase-carry", set: 1)

        let again = try fixture.reopened()
        #expect(again.record.timer?.startedAt == started)
        after(600)
        again.settleTimer()
        let set = try #require(again.record.sets.first { $0.exerciseID == "suitcase-carry" && $0.number == 1 })
        #expect(set.loggedAt == started.addingTimeInterval(45))
    }

    /// One set runs at a time: ▶ on another does nothing while one runs, and the grey ▶ of a later set none.
    @Test func oneSetRunsAtATime() throws {
        let (_, live) = try weighed()
        live.tick("suitcase-carry", set: 2)
        #expect(live.record.timer == nil)

        live.tick("suitcase-carry", set: 1)
        live.tick("copenhagen-plank", set: 1)
        #expect(live.record.timer?.exerciseID == "suitcase-carry")
    }

    /// A logged timed set taken back is not running: the tick takes it back, as any set's.
    @Test func aLoggedTimeIsTakenBackByItsTick() throws {
        let (_, live) = try weighed()
        live.tick("suitcase-carry", set: 1)
        after(20)
        live.tick("suitcase-carry", set: 1)
        live.tick("suitcase-carry", set: 1)

        #expect(try card("suitcase-carry", in: live).rows.first?.look == .next)
        #expect(live.record.timer == nil)
    }

    /// A weighted timed set with no weight: ▶ opens the time editor on it, and ✓ keeps the weight and starts it
    /// (the review of issue 159's fix).
    @Test func playWithNoWeightOpensTheTimeEditorAndKeepStartsIt() throws {
        let (_, live) = try fixture.started()
        live.tick("suitcase-carry", set: 1)
        let editor = try #require(live.editor)
        #expect(editor.produces == .seconds)
        #expect(editor.mode == .typing)

        live.editor?.type(weight: "70")
        live.saveEdit()
        #expect(live.editor == nil)
        #expect(live.record.timer?.number == 1)
        #expect(live.record.sets.first { $0.exerciseID == "suitcase-carry" }?.values.pounds == 70)
    }

    /// The running set's numbers open nothing: its time is the clock's until it stops.
    @Test func theRunningSetIsNotEdited() throws {
        let (_, live) = try weighed()
        live.tick("suitcase-carry", set: 1)
        live.edit("suitcase-carry", set: 1)

        #expect(live.editor == nil)
    }

    /// The time editor: minutes and seconds wheels, the seconds by the exercise's step (5 for a carry) counted
    /// from the time there and never rounded (0:52: 2, 7, … 57); the weight on its own wheel.
    @Test func theTimeEditorCountsFromTheTimeThere() throws {
        let (_, live) = try weighed()
        try fixture.store.logSet(
            exerciseID: "suitcase-carry",
            number: 1,
            values: SetValues(pounds: 70, seconds: 52),
            at: fixture.clock.now,
            in: .gmt
        )
        live.edit("suitcase-carry", set: 1)
        var editor = try #require(live.editor)

        #expect(editor.takesWeight)
        #expect(editor.amountCaption == "time")
        #expect(editor.minutes == 0)
        #expect(editor.seconds == 52)
        #expect(editor.secondWheel == [2, 7, 12, 17, 22, 27, 32, 37, 42, 47, 52, 57])
        #expect(editor.minuteWheel.first == 0)
        editor.minutes = 1
        #expect(editor.amount == 112)
        editor.seconds = 7
        #expect(editor.amount == 67)
    }

    /// On Ben's own Run + Hips: the Hip Mobility Flow (6:30, timed work) moves by 1 second, the Copenhagen Plank
    /// (a hold) by 5, and the Easy Run stays a tick with no editor (workout-notes, "Timed sets").
    @Test func bensTimedWorkMovesByOneSecondAndHisHoldByFive() throws {
        let fixture = try LiveFixture.bensTuesday()
        let (_, live) = try fixture.started()
        live.edit("hip-mobility-flow", set: 1)
        #expect(live.editor?.minutes == 6)
        #expect(live.editor?.seconds == 30)
        #expect(live.editor?.secondWheel.count == 60)

        live.cancelEdit()
        live.edit("copenhagen-plank", set: 1)
        #expect(live.editor?.secondWheel.count == 12)

        let run = try #require(live.cards.first { $0.card.id == "easy-run" }?.card)
        #expect(run.isClocked == false)
        #expect(run.editsSets == false)
    }

    /// 123 types a time as digits: 130 is 1:30, as the demo reads them; the field shows a time that way.
    @Test func aTimeIsTypedAsDigits() throws {
        let (_, live) = try weighed()
        live.edit("suitcase-carry", set: 2)
        live.editor?.mode = .typing
        #expect(live.editor?.amountText == "45")

        live.editor?.type(amount: "130")
        #expect(live.editor?.amount == 90)
        live.editor?.type(amount: "1:30")
        #expect(live.editor?.amount == nil)
    }

    /// Remaining sets keeps the time in the set opened and every later one not logged.
    @Test func aTimeIsKeptForTheRemainingSets() throws {
        let (_, live) = try weighed()
        live.edit("suitcase-carry", set: 2)
        live.editor?.seconds = 50
        live.editor?.scope = .remainingSets
        live.saveEdit()

        #expect(try card("suitcase-carry", in: live).rows.map(\.value) == ["0:45", "0:50", "0:50"])
    }

    /// Remaining sets from an earlier set never reaches the set running: its time is the clock's until it stops
    /// (the review of B2b).
    @Test func remainingSetsLeavesTheRunningSetAlone() throws {
        let (_, live) = try weighed()
        live.tick("suitcase-carry", set: 1)
        after(20)
        live.tick("suitcase-carry", set: 1)
        live.tick("suitcase-carry", set: 2)
        let endsAt = try #require(live.workout.running?.endsAt)

        live.edit("suitcase-carry", set: 1)
        live.editor?.seconds = 15
        live.editor?.scope = .remainingSets
        live.saveEdit()

        #expect(live.workout.running?.endsAt == endsAt)
        #expect(try card("suitcase-carry", in: live).rows.map(\.value) == ["0:15", "0:45", "0:15"])
    }

    /// A set time of 0:00 is no time: ✓ keeps nothing.
    @Test func aTimeOfNothingIsNotKept() throws {
        let (_, live) = try weighed()
        live.edit("suitcase-carry", set: 2)
        live.editor?.mode = .typing
        live.editor?.type(amount: "0")

        #expect(live.editor?.canKeep == false)
    }

    /// A typed time is shown again as the digits it was typed as: a hundred minutes and more is no time.
    @Test func aTypedTimeFitsItsField() throws {
        let (_, live) = try weighed()
        live.edit("suitcase-carry", set: 2)
        live.editor?.mode = .typing
        live.editor?.type(amount: "9999")
        #expect(live.editor?.amount == nil)
        live.editor?.type(amount: "9959")
        #expect(live.editor?.amount == 5999)
    }

    /// A start that fails is said, and nothing runs.
    @Test func aStartThatFailsIsSaid() throws {
        let failing = FailingStorage(fixture.store)
        let (_, live) = try fixture.started(failing)
        try fixture.store.saveSets(exerciseID: "suitcase-carry", [1: SetValues(pounds: 70, seconds: 45)])
        failing.failsWrites = true
        live.tick("suitcase-carry", set: 1)

        #expect(live.failure != nil)
        #expect(try fixture.store.openWorkout()?.timer == nil)
    }

    /// Issue 152, item 17 (Ben: "a half-done set should be saved"): Finish while a set runs logs the seconds done,
    /// and Workout complete counts it.
    @Test func finishingWhileASetRunsSavesTheTimeDone() throws {
        let (app, live) = try weighed()
        live.tick("suitcase-carry", set: 1)
        after(20)

        live.askToFinish()
        live.confirmFinish()

        let last = try #require(try fixture.store.lastTimes(of: ["suitcase-carry"])["suitcase-carry"])
        #expect(last.sets == [1: SetValues(pounds: 70, seconds: 20)])
        #expect(app.workout.complete?.stats.first { $0.label == "Sets" }?.parts.first == .number("1"))
    }

    /// Discard still keeps nothing, the set running included.
    @Test func discardingWhileASetRunsKeepsNothing() throws {
        let (_, live) = try weighed()
        live.tick("suitcase-carry", set: 1)
        after(20)

        live.confirmDiscard()

        #expect(try fixture.store.lastTimes(of: ["suitcase-carry"]).isEmpty)
        #expect(try fixture.store.openWorkout() == nil)
    }

    /// The set running is the exercise's start: Finish logs it, so the skip sheet never lists it (the review of
    /// #179).
    @Test func theExerciseRunningIsNotSkipped() throws {
        let (_, live) = try weighed()
        let before = live.skipSheet.rows.count
        live.tick("suitcase-carry", set: 1)

        live.askToFinish()

        #expect(live.skipSheet.rows.count == before - 1)
        #expect(!live.skipSheet.rows.contains { $0.id == "suitcase-carry" })
    }
}
