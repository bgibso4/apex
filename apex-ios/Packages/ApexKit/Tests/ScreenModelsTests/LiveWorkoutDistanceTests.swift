import ScreenModels
import Testing
import Training

/// Distances in the live workout (Ben, 2026-12-01, decision 7; his page is archived in `docs/decisions/`), on his
/// own Pillars' Sunday: the SkiErg, the Farmer's Carry and the sprints, members of one superset.
struct LiveWorkoutDistanceTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture.bensSunday()
    }

    private func card(_ id: String, in live: LiveWorkoutModel) throws -> ExerciseCard {
        try #require(live.cards.first { $0.card.id == id }?.card)
    }

    /// A distance alone: its meters in the load column, headed Meters, and a tick; nothing to its right (1A).
    @Test func aDistanceAloneIsInTheLoadColumn() throws {
        let (_, live) = try fixture.started()
        let card = try card("skierg-intervals", in: live)

        #expect(card.loadHeading == "Meters")
        #expect(card.valueHeading == nil)
        #expect(card.rows.map(\.load) == ["250", "250", "250"])
        #expect(card.rows.map(\.value) == ["", "", ""])
        #expect(card.editsSets)
    }

    /// A weight and a distance: Lb in the load column, Meters in the produced column (2A).
    @Test func aCarryHasItsWeightThenItsMeters() throws {
        let (_, live) = try fixture.started()
        try fixture.store.saveSets(exerciseID: "farmers-carry", [1: SetValues(pounds: 88, meters: 60)])
        let card = try card("farmers-carry", in: live)

        #expect(card.loadHeading == "Lb")
        #expect(card.valueHeading == "Meters")
        #expect(card.rows.first?.load == "88")
        #expect(card.rows.map(\.value) == ["60", "60", "60"])
    }

    /// A distance opens the set editor on a wheel of meters (4A), stepping by the distance's size (250 m by 50).
    @Test func aDistanceOpensTheEditorOnItsWheel() throws {
        let (_, live) = try fixture.started()
        live.edit("skierg-intervals", set: 1)
        let editor = try #require(live.editor)

        #expect(editor.takesWeight == false)
        #expect(editor.produces == .meters)
        #expect(editor.amountCaption == "meters")
        #expect(editor.amount == 250)
        #expect(editor.mode == .wheels)
        #expect(editor.amounts.prefix(6) == [0, 50, 100, 150, 200, 250])
    }

    /// The wheel's step follows the distance there: under 100 m by 10, under 1000 m by 50, else by 100.
    @Test(arguments: [(80, 10), (99, 10), (100, 50), (250, 50), (999, 50), (1000, 100), (1500, 100)])
    func theStepFollowsTheDistance(meters: Int, step: Int) {
        #expect(SetEditor.metersStep(from: meters) == step)
    }

    /// Counted from the number there, never rounded onto a grid: 255 m keeps its place, 5 m apart from 0.
    @Test func aDistanceOffTheStepKeepsItsPlace() throws {
        let (_, live) = try fixture.started()
        try fixture.store.saveSets(exerciseID: "skierg-intervals", [1: SetValues(meters: 255)])
        live.edit("skierg-intervals", set: 1)
        let editor = try #require(live.editor)

        #expect(editor.amounts.prefix(3) == [5, 55, 105])
        #expect(editor.amounts.contains(255))
        #expect(editor.amounts.contains(305))
    }

    /// A changed distance is kept with Remaining sets as a weight is.
    @Test func aDistanceIsKeptForTheRemainingSets() throws {
        let (_, live) = try fixture.started()
        live.edit("sprints", set: 2)
        live.editor?.amount = 60
        live.editor?.scope = .remainingSets

        live.saveEdit()

        let sprints = try #require(live.workout.exercises.first { $0.exercise.id == "sprints" })
        #expect(sprints.rows.map(\.values.meters) == [80, 60, 60])
    }

    /// 123 types any distance.
    @Test func aDistanceIsTyped() throws {
        let (_, live) = try fixture.started()
        live.edit("sprints", set: 1)
        live.editor?.mode = .typing
        live.editor?.type(amount: "75")

        live.saveEdit()

        let sprints = try #require(live.workout.exercises.first { $0.exercise.id == "sprints" })
        #expect(sprints.rows.first?.values.meters == 75)
    }
}

/// The editor on a carry, the shape with both a weight and a distance, and its wheel held still while it spins.
struct LiveWorkoutCarryEditorTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture.bensSunday()
    }

    /// No weight yet: it opens on 123, and ✓ waits for both numbers; then both are kept, the rest untouched,
    /// with Remaining sets in every later set not logged.
    @Test func aCarryKeepsItsWeightAndItsMeters() throws {
        let (_, live) = try fixture.started()
        live.edit("farmers-carry", set: 1)
        var editor = try #require(live.editor)
        #expect(editor.mode == .typing)
        #expect(editor.takesWeight)
        #expect(editor.amount == 60)
        #expect(!editor.canKeep)

        editor.type(weight: "88")
        #expect(editor.canKeep)
        editor.type(amount: "")
        #expect(!editor.canKeep)
        editor.type(amount: "50")
        editor.scope = .remainingSets
        live.editor = editor
        live.saveEdit()

        let carry = try #require(live.workout.exercises.first { $0.exercise.id == "farmers-carry" })
        #expect(carry.rows.map(\.values) == Array(repeating: SetValues(pounds: 88, meters: 50), count: 3))
    }

    /// Spinning never reshapes the wheel: it stays counted from the distance it opened on.
    @Test func theMetersWheelHoldsStillWhileItSpins() throws {
        let (_, live) = try fixture.started()
        live.edit("skierg-intervals", set: 1)
        var editor = try #require(live.editor)
        let wheel = editor.amounts

        editor.amount = 50
        #expect(editor.amounts == wheel)
        editor.amount = 1000
        #expect(editor.amounts == wheel)
    }

    /// A distance typed then shown on the wheel is where the wheel is counted from.
    @Test func aTypedDistanceAnchorsTheWheel() throws {
        let (_, live) = try fixture.started()
        live.edit("sprints", set: 1)
        var editor = try #require(live.editor)
        editor.mode = .typing
        editor.type(amount: "400")
        editor.mode = .wheels

        #expect(editor.amounts.prefix(3) == [0, 50, 100])
        #expect(editor.amounts.contains(400))
    }

    /// A number past what a field takes is no number, as a weight past 10,000 lb is.
    @Test func aDistancePastTheCeilingIsNoNumber() throws {
        let (_, live) = try fixture.started()
        live.edit("skierg-intervals", set: 1)
        var editor = try #require(live.editor)

        editor.type(amount: "9223372036854775807")
        #expect(editor.amount == nil)
        editor.type(amount: "100000")
        #expect(editor.amount == nil)
        editor.type(amount: "99999")
        #expect(editor.amount == 99_999)
    }
}
