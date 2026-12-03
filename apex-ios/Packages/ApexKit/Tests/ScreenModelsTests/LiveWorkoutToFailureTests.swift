import Foundation
import ScreenModels
import Testing
import Training

/// A set to failure (workout-notes, "Timed sets" and "The progression prompt"; logging-decisions, "Timed sets",
/// "Rest after a timed set"; the live demo's "Plank, to failure"): a timed set with no time to reach. Its target
/// reads "To failure", its time is empty until run, ▶ counts its clock up until ■, ■ logs the time held and starts
/// the prescribed rest; it never runs out, is never asked the progression prompt and is never a PR.
struct LiveWorkoutToFailureTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture.withFailure()
    }

    private func card(in live: LiveWorkoutModel) throws -> ExerciseCard {
        try #require(live.cards.first { $0.card.id == "plank" }?.card)
    }

    private func after(_ seconds: TimeInterval) {
        fixture.clock.now.addTimeInterval(seconds)
    }

    @Test func itsTargetReadsToFailureAndItsTimesAreEmpty() throws {
        let (_, live) = try fixture.started()
        let card = try card(in: live)

        #expect(card.isClocked)
        #expect(card.target == "To failure")
        #expect(card.valueHeading == "Time")
        #expect(card.rows.map(\.value) == ["", "", ""])
    }

    /// ▶ counts up, unlabelled, and never runs out however long he holds.
    @Test func theClockCountsUpAndNeverRunsOut() throws {
        let (_, live) = try fixture.started()
        live.tick("plank", set: 1)
        after(52)

        #expect(live.clock(of: "plank", at: live.moment) == CardClock(label: nil, time: "0:52", isRest: false))
        after(3600)
        #expect(live.timerRanOut(at: live.moment) == false)
        live.settleTimer()
        #expect(live.record.timer != nil)
    }

    /// ■ logs the time held and starts the prescribed rest.
    @Test func stopLogsTheTimeHeldAndStartsTheRest() throws {
        let (_, live) = try fixture.started()
        live.tick("plank", set: 1)
        after(52)
        live.tick("plank", set: 1)

        let set = try #require(live.record.sets.first { $0.exerciseID == "plank" && $0.number == 1 })
        #expect(set.values == SetValues(seconds: 52))
        #expect(try card(in: live).rows.first?.value == "0:52")
        // The prescribed rest of its kind, as after the carry's set time: never worked out from the time held.
        #expect(live.clock(of: "plank", at: live.moment) == CardClock(label: "Rest", time: "2:00", isRest: true))
    }

    /// Every set held and rated: no prompt, no record.
    @Test func noPromptAndNoRecord() throws {
        let (_, live) = try fixture.started()
        for number in 1...3 {
            live.tick("plank", set: number)
            after(40 + Double(number))
            live.tick("plank", set: number)
            after(90)
        }
        live.rate("plank", rpe: 6)

        let card = try card(in: live)
        #expect(card.progression == nil)
        #expect(card.hasRecord == false)
    }

    /// Finish while it runs logs the time held by then.
    @Test func finishingWhileItRunsSavesTheTimeHeld() throws {
        let (_, live) = try fixture.started()
        live.tick("plank", set: 1)
        after(47)

        live.askToFinish()
        live.confirmFinish()

        let last = try #require(try fixture.store.lastTimes(of: ["plank"])["plank"])
        #expect(last.sets == [1: SetValues(seconds: 47)])
    }

    /// A held set taken back and run again, then Finish: the time held this time, never the old one as a cap.
    @Test func aSetRunAgainSavesTheTimeHeldAgain() throws {
        let (_, live) = try fixture.started()
        live.tick("plank", set: 1)
        after(52)
        live.tick("plank", set: 1)
        live.tick("plank", set: 1)
        live.tick("plank", set: 1)
        after(90)

        live.askToFinish()
        live.confirmFinish()

        let last = try #require(try fixture.store.lastTimes(of: ["plank"])["plank"])
        #expect(last.sets == [1: SetValues(seconds: 90)])
    }
}
