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
        try store.setWeightUnit(.kilograms)
    }

    /// Last week's Barbell Row at `values` on all four sets, and Lat Pulldown at `pulldown` on three if given.
    private func lastWeek(_ values: SetValues = SetValues(pounds: 160, reps: 8), pulldown: SetValues? = nil) throws {
        var sets = ["barbell-row": [1: values, 2: values, 3: values, 4: values]]
        if let pulldown { sets["lat-pulldown"] = [1: pulldown, 2: pulldown, 3: pulldown] }
        try fixture.lastWeek(sets)
    }

    /// 60 kg as typed, and the pounds it is.
    private static func kilograms(_ kilograms: Double, reps: Int = 8) -> SetValues {
        SetValues(pounds: kilograms / 0.453_592_37, reps: reps, kilograms: kilograms)
    }

    private func card(_ live: LiveWorkoutModel) throws -> ExerciseCard {
        try #require(live.cards.first { $0.card.id == "barbell-row" }?.card)
    }

    private func rows(_ live: LiveWorkoutModel) throws -> [SetValues] {
        try #require(live.workout.exercises.first { $0.exercise.id == "barbell-row" }).rows.map(\.values)
    }

    /// The editor opens in kilograms: the weight shown, the wheel by 1.25 kg to 450, "kg" under it.
    @Test func theEditorIsInKilograms() throws {
        try lastWeek()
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

    /// 101.25 kg typed is kept as typed, beside the pounds it is, and reads back "101.25", in the card and the editor.
    @Test func aWeightTypedInKilogramsIsKeptAsTyped() throws {
        try lastWeek()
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
        try lastWeek()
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
        try lastWeek()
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
        try lastWeek()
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

    /// A weight typed on one set reaches the later sets as typed: "101.25" on each, logged as typed.
    @Test func aWeightTypedCarriesToTheNextSetsAsTyped() throws {
        try lastWeek()
        let (_, live) = try fixture.started()
        live.edit("barbell-row", set: 1)
        live.editor?.mode = .typing
        live.editor?.type(weight: "101.25")
        live.saveEdit()

        #expect(try card(live).rows.map(\.load) == ["101.25", "101.25", "101.25", "101.25"])
        live.tick("barbell-row", set: 2)
        #expect(try store.openWorkout()?.sets.first { $0.number == 2 }?.values.kilograms == 101.25)
    }

    /// Last week's sets typed in kilograms start this week's as typed: "100", never "99.9" or a rounded "100" in
    /// pounds alone.
    @Test func lastWeeksKilogramsStartTheseSetsAsTyped() throws {
        try lastWeek(Self.kilograms(100))
        let (_, live) = try fixture.started()

        #expect(try rows(live).map(\.kilograms) == [100, 100, 100, 100])
        #expect(try card(live).lastLine == "Last 100 kg × 8 · 8 · 8 · 8")
    }

    /// An exercise added again starts from its last time's sets; a weight typed today on its first set is carried
    /// whole, its last time's kilograms gone with its pounds.
    @Test func anAddedExercisesOldKilogramsNeverOutliveTheirPounds() throws {
        try lastWeek(pulldown: Self.kilograms(60, reps: 10))
        let (_, live) = try fixture.started()
        live.openAdd()
        live.pickRow("lat-pulldown")
        live.addPicked(next: true)
        let added = { try #require(live.workout.exercises.first { $0.exercise.id == "lat-pulldown" }).rows }
        #expect(try added().map(\.values.kilograms) == [60, 60, 60])

        live.edit("lat-pulldown", set: 1)
        live.editor?.weight = 65
        live.saveEdit()

        #expect(try added().map(\.values.kilograms) == [65, 65, 65])
        #expect(try added().allSatisfy { abs(($0.values.pounds ?? 0) - 65 / 0.453_592_37) < 0.000_001 })
    }

    /// In pounds, a set typed in kilograms reads "223.22"; written back as it reads (Edit session's field, after
    /// a set above it goes), it keeps its own weight.
    @Test func inPoundsAWeightWrittenAsItReadsKeepsTheKilograms() {
        let values = Self.kilograms(101.25)
        #expect(Measures.standard.weight(of: values) == "223.22")
        #expect(Measures.standard.holding(223.22, in: values) == values)
        #expect(Measures.standard.holding(225, in: values) == SetValues(pounds: 225, reps: 8))
    }

    /// Remaining sets with the weight left as it opened gives the opened set's weight whole. In kilograms a set of
    /// 160 lb (shown 72.6) puts 160 lb on a later set of 165 lb, never a "typed" 72.6 kg Ben did not type.
    @Test func remainingSetsUnchangedInKilogramsTypeNothingNew() throws {
        try lastWeek()
        let (app, live) = try fixture.started()
        try store.saveSets(exerciseID: "barbell-row", [3: SetValues(pounds: 165, reps: 8)])
        app.refresh()

        live.edit("barbell-row", set: 1)
        live.editor?.amount = 6
        live.editor?.scope = .remainingSets
        live.saveEdit()

        let sets = try rows(live)
        #expect(sets.map(\.pounds) == [160, 160, 160, 160])
        #expect(sets.allSatisfy { $0.kilograms == nil })
    }

    /// In pounds, a set typed at 101.25 kg left as it opened puts 101.25 kg as typed on a later set of 225 lb.
    @Test func remainingSetsUnchangedInPoundsCarryTheKilograms() throws {
        try lastWeek()
        let (app, live) = try fixture.started()
        live.edit("barbell-row", set: 1)
        live.editor?.mode = .typing
        live.editor?.type(weight: "101.25")
        live.saveEdit()
        try store.saveSets(exerciseID: "barbell-row", [3: SetValues(pounds: 225, reps: 8)])
        try store.setWeightUnit(.pounds)
        app.refresh()

        live.edit("barbell-row", set: 1)
        live.editor?.amount = 6
        live.editor?.scope = .remainingSets
        live.saveEdit()

        let sets = try rows(live)
        #expect(sets.map(\.kilograms) == [101.25, 101.25, 101.25, 101.25])
        #expect(Set(sets.map(\.pounds)).count == 1)
    }
}
