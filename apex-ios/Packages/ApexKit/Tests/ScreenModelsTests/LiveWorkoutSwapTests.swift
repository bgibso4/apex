import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The card's Swap and ••• › Add exercise (plan 2026-12-02-live-card-actions, section 5): the picker is All
/// exercises' list without what the workout holds; Swap swaps on a tap and offers Undo swap; Add picks a row and
/// places it next or at the end. Against the real store in memory (`LiveFixture`: Upper Strength · Heavy Pull).
struct LiveWorkoutSwapTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private func rowIDs(_ picker: ExercisePicker?) -> [Exercise.ID] {
        (picker?.sections ?? []).flatMap(\.rows).map(\.id)
    }

    @Test func swapIsOfferedUntilASetIsLogged() throws {
        let (_, live) = try fixture.started()
        #expect(live.swapLabel(of: "barbell-row") == "Swap")
        let row = try #require(live.workout.exercises.first { $0.exercise.id == "barbell-row" }?.rows.first)
        try fixture.store.logSet(
            exerciseID: "barbell-row", number: 1, values: row.values, at: fixture.clock.now, in: .gmt)
        #expect(live.swapLabel(of: "barbell-row") == nil)
    }

    @Test func thePickerLeavesOutWhatTheWorkoutHolds() throws {
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        let ids = rowIDs(live.picker)
        #expect(ids.contains("lat-pulldown"))
        #expect(!ids.contains("barbell-row"))
        #expect(!ids.contains("hammer-curl"))
        #expect(live.picker?.title == "Swap for today")
        #expect(live.picker?.line == "Barbell Row stays in the program")
    }

    @Test func aTapSwapsAndUndoSwapBringsThePlannedOneBack() throws {
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        live.pickRow("lat-pulldown")

        #expect(live.picker == nil)
        let ids = live.workout.exercises.map(\.exercise.id)
        #expect(ids.prefix(2) == ["weighted-pull-up", "lat-pulldown"])
        #expect(live.workout.exercises[1].replaced?.id == "barbell-row")
        #expect(live.swapLabel(of: "lat-pulldown") == "Undo swap")
        #expect(live.openExercise == "lat-pulldown")

        live.swapTapped("lat-pulldown")
        #expect(live.workout.exercises[1].exercise.id == "barbell-row")
        #expect(live.openExercise == "barbell-row")
    }

    @Test func addPicksARowThenPlacesItNext() throws {
        let (_, live) = try fixture.started()
        live.openAdd()
        #expect(live.picker?.title == "Add exercise")
        live.pickRow("lat-pulldown")
        #expect(live.picker?.picked == "lat-pulldown")

        live.addPicked(next: true)

        #expect(live.picker == nil)
        let ids = live.workout.exercises.map(\.exercise.id)
        #expect(ids.prefix(2) == ["weighted-pull-up", "lat-pulldown"])
        #expect(live.workout.exercises[1].isAdded)
        #expect(live.workout.exercises[1].rows.count == 3)
        #expect(live.openExercise == "lat-pulldown")
    }

    @Test func addToEndPutsItLast() throws {
        let (_, live) = try fixture.started()
        live.openAdd()
        live.pickRow("lat-pulldown")
        live.addPicked(next: false)
        #expect(live.workout.exercises.last?.exercise.id == "lat-pulldown")
    }

    @Test func aTappedRowTappedAgainIsLetGo() throws {
        let (_, live) = try fixture.started()
        live.openAdd()
        live.pickRow("lat-pulldown")
        live.pickRow("lat-pulldown")
        #expect(live.picker?.picked == nil)
    }

    @Test func aSwapThatFailsIsSaidAndChangesNothing() throws {
        let failing = FailingStorage(fixture.store)
        let (_, live) = try fixture.started(failing)
        live.swapTapped("barbell-row")
        failing.failsWrites = true
        live.pickRow("lat-pulldown")
        #expect(live.failure != nil)
        #expect(live.workout.exercises[1].exercise.id == "barbell-row")
    }
}
