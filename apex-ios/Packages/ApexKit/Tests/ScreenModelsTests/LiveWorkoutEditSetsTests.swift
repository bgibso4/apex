import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// ••• › Edit sets (plan 2026-12-03-edit-sets; Ben, 2026-12-03: "Yeah D for edit sets"): a set not logged taken
/// away, a set added with the last set's numbers, ✓ grey until a change, ✓ keeping all in one write and ✕ nothing.
/// Against the real store in memory (`LiveFixture`: Upper Strength · Heavy Pull, Barbell Row's four sets).
struct LiveWorkoutEditSetsTests {
    private static let row = "barbell-row"
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private func rows(_ live: LiveWorkoutModel, _ id: Exercise.ID = row) -> [LiveWorkout.Row] {
        live.shownWorkout.exercises.first { $0.exercise.id == id }?.rows ?? []
    }

    /// Logs Barbell Row's sets `numbers` at 165 lb × 8, as the store keeps a tick.
    private func log(_ numbers: Int...) throws {
        for number in numbers {
            try fixture.store.logSet(
                exerciseID: Self.row,
                number: number,
                values: SetValues(pounds: 165, reps: 8),
                at: fixture.clock.now,
                in: .gmt
            )
        }
    }

    @Test func editSetsOpensOnTheExercisesWithNothingChanged() throws {
        let (_, live) = try fixture.started()
        live.show(.warmUp)
        live.editSets()
        #expect(live.isEditingSets)
        #expect(live.part == .exercises)
        #expect(!live.canKeepSets)
    }

    /// A logged set can never go; a set not logged can, and the sets after it close up.
    @Test func onlyASetNotLoggedCanGo() throws {
        let (_, live) = try fixture.started()
        try log(1, 2)
        live.editSets()
        #expect(!live.canRemoveSet(Self.row, 1))
        live.removeSet(Self.row, 1)
        #expect(rows(live).count == 4)

        live.removeSet(Self.row, 3)
        #expect(rows(live).map(\.number) == [1, 2, 3])
        #expect(rows(live).map(\.isLogged) == [true, true, false])
        #expect(live.canKeepSets)
    }

    /// Add set: after the last, not logged, with the last set's weight and reps.
    @Test func addSetCopiesTheLastSet() throws {
        let (_, live) = try fixture.started()
        live.editSets()
        let last = try #require(rows(live).last)
        live.addSet(Self.row)
        let added = try #require(rows(live).last)
        #expect(rows(live).count == 5)
        #expect(added.values == last.values)
        #expect(!added.isLogged)
        #expect(live.felt?.tap == .light)
    }

    /// An added set removed again is no change: ✓ is grey again.
    @Test func checkIsGreyUntilSomethingWouldChange() throws {
        let (_, live) = try fixture.started()
        live.editSets()
        live.addSet(Self.row)
        #expect(live.canKeepSets)
        live.removeSet(Self.row, 5)
        #expect(!live.canKeepSets)
    }

    /// An exercise keeps one set at least.
    @Test func theLastSetCannotGo() throws {
        let (_, live) = try fixture.started()
        live.editSets()
        for _ in 1...3 { live.removeSet(Self.row, 1) }
        #expect(rows(live).count == 1)
        #expect(!live.canRemoveSet(Self.row, 1))
    }

    /// ✓ keeps every change in one write; the workout reads them back, and the view closes with success.
    @Test func checkKeepsTheChanges() throws {
        let (_, live) = try fixture.started()
        try log(1, 2)
        live.editSets()
        live.removeSet(Self.row, 4)
        live.addSet("weighted-pull-up")
        live.keepSets()

        #expect(!live.isEditingSets)
        #expect(live.felt?.tap == .success)
        let record = try #require(try fixture.store.openWorkout())
        #expect(record.setCounts[Self.row] == 3)
        #expect(record.setCounts["weighted-pull-up"] == 5)
        #expect(rows(live).count == 3)
    }

    /// ✕ with nothing changed closes; with a change it asks, and Discard keeps nothing.
    @Test func crossKeepsNothing() throws {
        let (_, live) = try fixture.started()
        live.editSets()
        live.closeSets()
        #expect(!live.isEditingSets)

        live.editSets()
        live.removeSet(Self.row, 4)
        live.closeSets()
        #expect(live.isAskingToDiscardSets)
        #expect(live.isEditingSets)
        live.discardSets()
        #expect(!live.isEditingSets)
        #expect(try fixture.store.openWorkout()?.setCounts.isEmpty == true)
        #expect(rows(live).count == 4)
    }

    /// The lead's care (b): a kill while editing finds the workout as it was before the view opened.
    @Test func aKillWhileEditingFindsTheWorkoutAsItWas() throws {
        let (_, live) = try fixture.started()
        live.editSets()
        live.removeSet(Self.row, 4)
        live.addSet("weighted-pull-up")
        let reopened = try fixture.reopened()
        #expect(!reopened.isEditingSets)
        #expect(rows(reopened).count == 4)
    }

    /// Kept, the count survives a kill.
    @Test func theKeptCountSurvivesAKill() throws {
        let (_, live) = try fixture.started()
        live.editSets()
        live.addSet(Self.row)
        live.keepSets()
        #expect(rows(try fixture.reopened()).count == 5)
    }

    /// While editing, a tick and a tap on the numbers do nothing.
    @Test func whileEditingTicksAndNumbersDoNothing() throws {
        let (_, live) = try fixture.started()
        live.editSets()
        live.tick(Self.row, set: 1)
        live.edit(Self.row, set: 1)
        #expect(live.editor == nil)
        #expect(rows(live).first?.isLogged == false)
    }

    /// A write that fails is said and the view stays, its changes held.
    @Test func aWriteThatFailsIsSaid() throws {
        let fixture = try LiveFixture()
        let storage = FailingStorage(fixture.store)
        let (_, live) = try fixture.started(storage)
        live.editSets()
        live.removeSet(Self.row, 4)
        storage.failsWrites = true
        live.keepSets()
        #expect(live.failure != nil)
        #expect(live.failureTitle == "Could not keep the sets")
        #expect(live.isEditingSets)
        #expect(rows(live).count == 3)
    }

    /// In kilograms a main lift is planned to the 2.5 kg step; the edit view draws it, and Add set copies it, at
    /// that step, not the pound default (review of #313).
    @Test func inKilogramsTheEditViewKeepsTheKilogramStep() throws {
        try fixture.store.setWeightUnit(.kilograms)
        try fixture.store.setEstimatedMax(260, for: "weighted-pull-up")
        let (_, live) = try fixture.started()
        let planned = rows(live, "weighted-pull-up").map(\.values)
        live.editSets()
        live.addSet("weighted-pull-up")
        let drawn = rows(live, "weighted-pull-up").map(\.values)
        #expect(Array(drawn.prefix(planned.count)) == planned)
        #expect(drawn.last == planned.last)
    }

    /// Workout complete counts what was done: a set removed is not a set skipped.
    @Test func workoutCompleteCountsTheKeptSets() throws {
        let (_, live) = try fixture.started()
        live.editSets()
        for number in [4, 3, 2] { live.removeSet(Self.row, number) }
        live.keepSets()
        try log(1)
        #expect(live.shownWorkout.exercises.first { $0.exercise.id == Self.row }?.isFinished == true)
    }

    /// Workout complete's Sets are counted against the sets Edit sets left, as the live workout counted them: Barbell
    /// Row cut from four to one takes three from what was planned.
    @Test func workoutCompletesSetsAreOfTheEditedPlan() throws {
        let (app, live) = try fixture.started()
        let planned = live.workout.exercises.flatMap(\.rows).count
        live.editSets()
        for number in [4, 3, 2] { live.removeSet(Self.row, number) }
        live.keepSets()
        try log(1)

        try #require(app.workout.live).confirmFinish()

        let sets = try #require(app.workout.complete?.stats.first { $0.label == "Sets" })
        #expect(sets == SummaryStat([.number("1"), .unit(" / \(planned - 3)")], label: "Sets"))
    }

    // MARK: Each row its own while sets close up (the README's locked moment: the removed set slides out, the rows
    // below rise into its place)

    private func keys(_ live: LiveWorkoutModel) -> [Int] {
        rows(live).map { live.setKey(Self.row, $0.number) }
    }

    /// Outside the edit view, and in it before a change, a set's key is its number.
    @Test func aSetsKeyIsItsNumberUntilAChange() throws {
        let (_, live) = try fixture.started()
        #expect(keys(live) == [1, 2, 3, 4])
        live.editSets()
        #expect(keys(live) == [1, 2, 3, 4])
    }

    /// Set 2 removed: the sets after it close up to 2 and 3 but keep their keys, so the row that leaves is set 2's
    /// and the rows below it are the ones that rise.
    @Test func theSetsAfterARemovedOneKeepTheirKeys() throws {
        let (_, live) = try fixture.started()
        live.editSets()
        live.removeSet(Self.row, 2)
        #expect(keys(live) == [1, 3, 4])
    }

    /// An added set's key is past every set there before, and never one a set kept has.
    @Test func anAddedSetHasAKeyOfItsOwn() throws {
        let (_, live) = try fixture.started()
        live.editSets()
        live.removeSet(Self.row, 1)
        live.addSet(Self.row)
        let shown = keys(live)
        #expect(shown.prefix(3) == [2, 3, 4])
        #expect(Set(shown).count == 4)
        #expect(shown[3] > 4)
    }
}
