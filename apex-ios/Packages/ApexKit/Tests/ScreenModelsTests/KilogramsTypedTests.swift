import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// A weight typed in kilograms is kept exactly as typed (Ben, 2026-12-03, issue 262, 4: "a weight typed in kg is kept
/// exactly in its own column"), from the live set editor (units plan U5). The run is `LiveFixture`'s; Barbell Row was
/// done last week at 160 × 8, so its sets open at 160 lb, 72.6 kg.
struct KilogramsTypedTests {
    private let fixture: LiveFixture
    private var store: Store { fixture.store }

    init() throws {
        fixture = try LiveFixture()
        let row = SetValues(pounds: 160, reps: 8)
        try fixture.lastWeek(["barbell-row": [1: row, 2: row, 3: row, 4: row]])
        try store.setWeightUnit(.kilograms)
    }

    private func card(_ live: LiveWorkoutModel) throws -> ExerciseCard {
        try #require(live.cards.first { $0.card.id == "barbell-row" }?.card)
    }

    private func rows(_ live: LiveWorkoutModel) throws -> [SetValues] {
        try #require(live.workout.exercises.first { $0.exercise.id == "barbell-row" }).rows.map(\.values)
    }

    /// The editor opens in kilograms: the weight shown, the wheel by 1.25 kg to 450, "kg" under it.
    @Test func theEditorIsInKilograms() throws {
        let (_, live) = try fixture.started()
        live.edit("barbell-row", set: 2)
        let editor = try #require(live.editor)

        #expect(editor.weight == 72.6)
        #expect(editor.weightCaption == "kg")
        #expect(editor.weights.prefix(3) == [0, 1.25, 2.5])
        #expect(editor.weights.last == 450)
        #expect(editor.weights.contains(72.6))
        #expect(editor.written(101.25) == "101.25")
    }

    /// 100 kg typed is kept as typed, beside the pounds it is, and reads back "100", in the card and the editor.
    @Test func aWeightTypedInKilogramsIsKeptAsTyped() throws {
        let (_, live) = try fixture.started()
        live.edit("barbell-row", set: 2)
        var editor = try #require(live.editor)
        editor.mode = .typing
        editor.type(weight: "101.25")
        live.editor = editor

        live.saveEdit()

        let set = try rows(live)[1]
        #expect(set.kilograms == 101.25)
        #expect(abs((set.pounds ?? 0) - 101.25 / 0.453_592_37) < 0.000_001)
        #expect(try store.openWorkout()?.sets.first { $0.number == 2 }?.values == set)
        #expect(try card(live).rows[1].load == "101.25")
        live.edit("barbell-row", set: 2)
        #expect(live.editor?.weight == 101.25)
        #expect(live.editor?.weightText == "101.25")
    }

    /// ✓ on a weight kept as it opened keeps the set's own: pounds as they were, kilograms as typed, in either unit.
    @Test func aWeightKeptUnchangedKeepsWhatWasTyped() throws {
        let (app, live) = try fixture.started()
        live.edit("barbell-row", set: 1)
        live.editor?.weight = 100
        live.saveEdit()
        let typed = try rows(live)[0]

        live.edit("barbell-row", set: 1)
        live.editor?.amount = 6
        live.saveEdit()
        #expect(try rows(live)[0].kilograms == 100)
        #expect(try rows(live)[0].pounds == typed.pounds)

        try store.setWeightUnit(.pounds)
        app.refresh()
        live.edit("barbell-row", set: 1)
        live.editor?.amount = 5
        live.saveEdit()
        #expect(try rows(live)[0] == SetValues(pounds: typed.pounds, reps: 5, kilograms: 100))
    }

    /// Remaining sets: each later set takes the weight typed, a set already showing it keeps its own.
    @Test func remainingSetsTakeTheWeightTyped() throws {
        let (_, live) = try fixture.started()
        live.edit("barbell-row", set: 2)
        live.editor?.weight = 75
        live.editor?.scope = .remainingSets
        live.saveEdit()

        let sets = try rows(live)
        #expect(sets.map(\.kilograms) == [nil, 75, 75, 75])
        #expect(sets[0].pounds == 160)
    }

    /// Typed again in pounds, the set holds pounds alone: the kilograms typed before are no longer its weight.
    @Test func aWeightTypedInPoundsHoldsNoKilograms() throws {
        let (app, live) = try fixture.started()
        live.edit("barbell-row", set: 1)
        live.editor?.weight = 100
        live.saveEdit()
        try store.setWeightUnit(.pounds)
        app.refresh()

        live.edit("barbell-row", set: 1)
        live.editor?.weight = 225
        live.saveEdit()

        #expect(try rows(live)[0].pounds == 225)
        #expect(try rows(live)[0].kilograms == nil)
    }
}
