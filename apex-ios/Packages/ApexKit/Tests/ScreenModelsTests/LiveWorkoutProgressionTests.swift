import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The progression prompt in the live workout (plan 2026-12-01-workout-finishing, 6c), against the real store in
/// memory: what the card says, ✓, ✕ and Undo, the card held open while it asks, a card left unanswered, and next
/// session's weight (`LiveFixture`: the Workout demo's Pillars, on Thursday 2026-08-20; Barbell Row is an
/// accessory of 4 × 8 at RPE ≤ 8).
struct LiveWorkoutProgressionTests {
    private let fixture: LiveFixture
    private var store: Store { fixture.store }
    private static let row = "barbell-row"

    init() throws {
        fixture = try LiveFixture()
    }

    /// Today's workout with Barbell Row's four sets logged at `pounds` × `reps` and rated `rpe`, its card open.
    private func rated(_ rpe: Int, pounds: Double = 165, reps: [Int] = [8, 8, 8, 8]) throws -> LiveWorkoutModel {
        let (_, live) = try fixture.started()
        for (index, count) in reps.enumerated() {
            try store.logSet(
                exerciseID: Self.row,
                number: index + 1,
                values: SetValues(pounds: pounds, reps: count),
                at: fixture.clock.now,
                in: .gmt
            )
        }
        live.open(Self.row)
        live.rate(Self.row, rpe: rpe)
        return live
    }

    private func card(_ live: LiveWorkoutModel, _ id: String = row) -> ExerciseCard? {
        live.cards.first { $0.card.id == id }?.card
    }

    @Test func feltEasyAsksToGoUpAStep() throws {
        let live = try rated(7)
        #expect(card(live)?.progression == .asking(words: "Felt easy. Go to", amount: "170 lb", isUp: true))
    }

    @Test func ratedAtTheCapNothingIsAsked() throws {
        let live = try rated(8)
        #expect(card(live)?.progression == nil)
    }

    @Test func feltHardTwiceAsksToDropAStep() throws {
        let hard = SetValues(pounds: 165, reps: 6)
        try fixture.lastWeek([Self.row: [1: hard, 2: hard, 3: hard, 4: hard]], ratings: [Self.row: 9])
        let live = try rated(10)
        #expect(card(live)?.progression == .asking(words: "Felt hard twice. Drop to", amount: "160 lb", isUp: false))
    }

    /// The card stays open while it asks: letting the slider go does not close it.
    @Test func theCardHoldsOpenWhileItAsks() throws {
        let live = try rated(7)
        live.ratingLetGo(Self.row)
        #expect(live.openExercise == Self.row)
    }

    @Test func takingItKeepsTheAnswerAndClosesTheCard() throws {
        let live = try rated(7)
        live.answer(Self.row, taken: true)
        #expect(
            live.record.answers[Self.row]
                == ProgressionAnswer(Progression(direction: .stepUp, pounds: 170), taken: true))
        #expect(card(live)?.progression == .answered(words: "↑ Next session · 170 lb", isMoss: true))
        #expect(live.openExercise == "weighted-pull-up")
    }

    @Test func keepingTheWeightSaysWhatNextSessionStartsFrom() throws {
        let live = try rated(7)
        live.answer(Self.row, taken: false)
        #expect(card(live)?.progression == .answered(words: "Next session · 165 lb", isMoss: false))
        #expect(live.openExercise == "weighted-pull-up")
    }

    @Test func aDropTakenIsGrey() throws {
        let hard = SetValues(pounds: 165, reps: 6)
        try fixture.lastWeek([Self.row: [1: hard, 2: hard, 3: hard, 4: hard]], ratings: [Self.row: 9])
        let live = try rated(10)
        live.answer(Self.row, taken: true)
        #expect(card(live)?.progression == .answered(words: "↓ Next session · 160 lb", isMoss: false))
    }

    @Test func undoAsksAgain() throws {
        let live = try rated(7)
        live.answer(Self.row, taken: true)
        live.open(Self.row)
        live.undoAnswer(Self.row)
        #expect(live.record.answers.isEmpty)
        #expect(card(live)?.progression == .asking(words: "Felt easy. Go to", amount: "170 lb", isUp: true))
    }

    /// Leaving the prompt unanswered counts as ✕, and it does not come back that session (APEX README).
    @Test func aCardLeftAskingIsAnsweredNo() throws {
        let live = try rated(7)
        live.open("overhead-press")
        #expect(live.record.answers[Self.row]?.taken == false)
        live.open(Self.row)
        #expect(card(live)?.progression == .answered(words: "Next session · 165 lb", isMoss: false))
    }

    @Test func closingACardLeftAskingIsAnsweredNo() throws {
        let live = try rated(7)
        live.close(Self.row)
        #expect(live.record.answers[Self.row]?.taken == false)
    }

    @Test func aWriteThatFailsIsSaidAndTheCardStays() throws {
        let failing = FailingStorage(store)
        let (_, live) = try fixture.started(failing)
        for number in 1...4 {
            try store.logSet(
                exerciseID: Self.row,
                number: number,
                values: SetValues(pounds: 165, reps: 8),
                at: fixture.clock.now,
                in: .gmt
            )
        }
        live.open(Self.row)
        live.rate(Self.row, rpe: 7)
        failing.failsWrites = true

        live.answer(Self.row, taken: true)

        #expect(live.failure != nil)
        #expect(live.openExercise == Self.row)
        #expect(live.record.answers.isEmpty)
    }

    /// Next session: every set starts from the weight taken (the last time logged 165, and ✓ took 170).
    @Test func theWeightTakenIsWhereNextSessionStarts() throws {
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        let before = fixture.clock.now.addingTimeInterval(-7 * 86_400)
        try store.startWorkout(week: 2, sessionID: "upper-strength-heavy-pull", at: before, in: .gmt)
        for number in 1...4 {
            try store.logSet(
                exerciseID: Self.row, number: number, values: SetValues(pounds: 165, reps: 8), at: before, in: .gmt)
        }
        try store.answer(
            exerciseID: Self.row, ProgressionAnswer(Progression(direction: .stepUp, pounds: 170), taken: true))
        try store.finishWorkout(at: before.addingTimeInterval(3600))

        let (_, live) = try fixture.started()

        #expect(live.workout.exercises[1].rows.map(\.values.pounds) == [170, 170, 170, 170])
        #expect(card(live)?.lastLine == "Last 165 lb × 8 · 8 · 8 · 8")
    }

    /// A last set ticked again after an answer: the answer is worked out again, and the card stays open asking
    /// (the review of 169).
    @Test func aLastSetTickedAgainAsksAgainWithTheCardOpen() throws {
        let live = try rated(7)
        live.answer(Self.row, taken: true)
        live.open(Self.row)
        live.tick(Self.row, set: 4)
        live.tick(Self.row, set: 4)
        #expect(live.openExercise == Self.row)
        #expect(card(live)?.progression == .asking(words: "Felt easy. Go to", amount: "170 lb", isUp: true))
    }

    @Test func ratedAgainAfterAnAnswerItAsksAgain() throws {
        let live = try rated(7)
        live.answer(Self.row, taken: true)
        live.open(Self.row)
        live.rate(Self.row, rpe: 6)
        #expect(card(live)?.progression == .asking(words: "Felt easy. Go to", amount: "170 lb", isUp: true))
    }

    // MARK: A timed set (plan 2026-12-03-timed-progression; README :124)

    /// Suitcase Carry's three sets of 0:45 logged at 70 lb and rated `rpe`, its card open (the live demo's Timed
    /// sets switch: `LiveFixture.withCarry`, a step of 15 s).
    private static func carried(_ rpe: Int) throws -> LiveWorkoutModel {
        let fixture = try LiveFixture.withCarry()
        let (_, live) = try fixture.started()
        for number in 1...3 {
            try fixture.store.logSet(
                exerciseID: "suitcase-carry",
                number: number,
                values: SetValues(pounds: 70, seconds: 45),
                at: fixture.clock.now,
                in: .gmt
            )
        }
        live.open("suitcase-carry")
        live.rate("suitcase-carry", rpe: rpe)
        return live
    }

    @Test func aTimedSetFeltEasyAsksToGoToItsNextTime() throws {
        let live = try Self.carried(6)
        #expect(
            card(live, "suitcase-carry")?.progression
                == .asking(words: "Felt easy. Go to", amount: "1:00", isUp: true))
    }

    @Test func keepingTheTimeSaysTheTimeKept() throws {
        let live = try Self.carried(6)
        live.answer("suitcase-carry", taken: false)
        #expect(
            card(live, "suitcase-carry")?.progression == .answered(words: "Next session · 0:45", isMoss: false))
    }

    @Test func takingTheTimeSaysTheTimeTaken() throws {
        let live = try Self.carried(6)
        live.answer("suitcase-carry", taken: true)
        #expect(
            live.record.answers["suitcase-carry"]
                == ProgressionAnswer(Progression(direction: .stepUp, target: .seconds(60)), taken: true))
        #expect(
            card(live, "suitcase-carry")?.progression == .answered(words: "↑ Next session · 1:00", isMoss: true))
    }
}
