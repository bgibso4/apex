import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The live workout, Workout complete and the lock-screen card in the Weight setting (README "Units"; units plan U2),
/// against the real store in memory (`LiveFixture`: the Workout demo's Pillars on Thursday 2026-08-20). Barbell Row
/// was done last week at 160 × 8 and Weighted Pull-up at 42.5 × 8. In pounds every word is as the live tests say;
/// here, the same in kilograms. The set editor stays in pounds until kilograms can be typed (U5).
struct LiveUnitsTests {
    private let fixture: LiveFixture
    private var store: Store { fixture.store }

    init() throws {
        fixture = try LiveFixture()
        let row = SetValues(pounds: 160, reps: 8)
        try fixture.lastWeek(
            [
                "barbell-row": [1: row, 2: row, 3: row, 4: row],
                "weighted-pull-up": [1: SetValues(pounds: 42.5, reps: 8)],
            ],
            ratings: ["barbell-row": 8])
    }

    private func log(_ id: String, _ number: Int, _ values: SetValues) throws {
        try store.logSet(exerciseID: id, number: number, values: values, at: fixture.clock.now, in: .gmt)
    }

    private func card(_ live: LiveWorkoutModel, _ id: String = "barbell-row") throws -> ExerciseCard {
        try #require(live.cards.first { $0.card.id == id }?.card)
    }

    /// The Last line and the set rows' weights in kilograms, to one decimal.
    @Test func theCardsAreInKilograms() throws {
        try store.setWeightUnit(.kilograms)
        let (_, live) = try fixture.started()

        // 160 lb: 72.6 kg.
        #expect(try card(live).lastLine == "Last 72.6 kg × 8 · 8 · 8 · 8 · RPE 8")
        #expect(try card(live).rows.map(\.load) == ["72.6", "72.6", "72.6", "72.6"])
    }

    /// A main lift's weight is filled in from its est. 1RM to the setting's step: 2.5 kg, so the set shows the
    /// weight the plan shows (U3's `Measures.plannedWeight`), never one a pound step put at "117.9".
    @Test func aMainLiftIsFilledInToTheKilogramStep() throws {
        try store.setWeightUnit(.kilograms)
        try store.setEstimatedMax(260, for: "weighted-pull-up")
        let (_, live) = try fixture.started()

        let entry = try #require(live.workout.exercises.first { $0.exercise.id == "weighted-pull-up" })
        let percent = try #require(entry.planned.percent)
        let kilograms = Measures(Units(weight: .kilograms, distance: .miles))
        let filled = try #require(entry.rows.first?.values.pounds)
        #expect(filled == kilograms.plannedWeight(percent: percent, of: 260))
        let shown = try #require(Double(try card(live, "weighted-pull-up").rows[0].load))
        #expect(shown.remainder(dividingBy: 2.5) == 0)
        #expect(filled != Measures.standard.plannedWeight(percent: percent, of: 260))
    }

    /// The prompt offers its weight in kilograms; ✕ says the weight kept in kilograms.
    @Test func theProgressionPromptIsInKilograms() throws {
        try store.setWeightUnit(.kilograms)
        let (_, live) = try fixture.started()
        for number in 1...4 { try log("barbell-row", number, SetValues(pounds: 165, reps: 8)) }
        live.open("barbell-row")
        live.rate("barbell-row", rpe: 7)

        // 170 lb offered: 77.1 kg.
        #expect(try card(live).progression == .asking(words: "Felt easy. Go to", weight: "77.1 kg", isUp: true))
        live.answer("barbell-row", taken: false)
        // 165 lb kept: 74.8 kg.
        #expect(try card(live).progression == .answered(words: "Next session · 74.8 kg", isMoss: false))
    }

    /// A change in Settings mid-workout shows on the workout's next read.
    @Test func aChangeInSettingsShowsOnTheNextRead() throws {
        let (app, live) = try fixture.started()
        #expect(try card(live).lastLine == "Last 160 lb × 8 · 8 · 8 · 8 · RPE 8")

        try store.setWeightUnit(.kilograms)
        app.refresh()

        #expect(try card(live).lastLine == "Last 72.6 kg × 8 · 8 · 8 · 8 · RPE 8")
    }

    /// The lock-screen card's words and big number in kilograms.
    @Test func theLockScreenCardIsInKilograms() throws {
        try store.setWeightUnit(.kilograms)
        let (app, live) = try fixture.started()
        try log("barbell-row", 1, SetValues(pounds: 160, reps: 8))
        app.refresh()

        let exercise = try #require(live.glance.exercise)
        #expect(exercise.name == "Barbell Row")
        #expect(exercise.words == "72.6 kg × 8")
        #expect(exercise.big == "72.6")
    }

    /// Workout complete's PRs in kilograms: a weight to one decimal, an est. 1RM and its gain to the whole kilogram.
    @Test func workoutCompleteIsInKilograms() throws {
        try store.setWeightUnit(.kilograms)
        let (app, live) = try fixture.started()
        for number in 1...4 {
            try log("weighted-pull-up", number, SetValues(pounds: 45, reps: 5))
            try log("barbell-row", number, SetValues(pounds: 165, reps: 8))
        }
        live.confirmFinish()

        let complete = try #require(app.workout.complete)
        #expect(
            complete.records == [
                // 45 lb over 42.5: 20.4 kg, +1.1.
                WorkoutComplete.Row(name: "Weighted Pull-up", kind: "5-rep record", value: "20.4 kg", gain: "+1.1"),
                // 209 lb over 202.7: 95 kg over 92.
                WorkoutComplete.Row(name: "Barbell Row", kind: "Est. 1RM PR", value: "95 kg", gain: "+3"),
            ])
    }

    /// A failed read of the setting is said; the workout stays open, in the unit it was shown in.
    @Test func aFailedReadOfTheSettingIsSaid() throws {
        let storage = FailingStorage(store)
        storage.failsUnitsRead = true

        let (_, live) = try fixture.started(storage)

        #expect(live.failureTitle == "Could not read your Weight setting")
        #expect(try card(live).lastLine == "Last 160 lb × 8 · 8 · 8 · 8 · RPE 8")
    }

    /// A read that fails after one in kilograms keeps kilograms, and is said once: dismissed, the next read (each set
    /// logged reads again) does not bring it back. A read that works again shows the setting.
    @Test func aSettingThatStopsBeingReadIsSaidOnceAndKeepsTheUnit() throws {
        try store.setWeightUnit(.kilograms)
        let storage = FailingStorage(store)
        let (app, live) = try fixture.started(storage)

        storage.failsUnitsRead = true
        try log("barbell-row", 1, SetValues(pounds: 160, reps: 8))
        app.refresh()
        #expect(live.failureTitle == "Could not read your Weight setting")
        #expect(try card(live).lastLine == "Last 72.6 kg × 8 · 8 · 8 · 8 · RPE 8")

        live.failure = nil
        try log("barbell-row", 2, SetValues(pounds: 160, reps: 8))
        app.refresh()
        #expect(live.failure == nil)

        storage.failsUnitsRead = false
        try store.setWeightUnit(.pounds)
        app.refresh()
        #expect(try card(live).lastLine == "Last 160 lb × 8 · 8 · 8 · 8 · RPE 8")
    }

    /// A failed read of the last sets, said as the workout opens, is not replaced by a failed read of the setting,
    /// which is said on the next read once that alert is dismissed.
    @Test func aFailedReadOfTheSettingDoesNotHideAnEarlierFailure() throws {
        let storage = FailingStorage(store)
        storage.failsLastTimesRead = true
        storage.failsUnitsRead = true

        let (app, live) = try fixture.started(storage)
        #expect(live.failureTitle == "Could not read your last sets")

        live.failure = nil
        app.refresh()
        #expect(live.failureTitle == "Could not read your Weight setting")
    }
}
