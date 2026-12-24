import Foundation
import ScreenModels
import Store
import Testing
import Training

/// Swap on an exercise Ben added to a program's workout: it replaces the added one, as in a workout without a
/// program (Ben, 2026-12-05: "Show Swap, as the mock"; `WithoutProgramLiveTests`). Against the real store in memory
/// (`LiveFixture`: Upper Strength · Heavy Pull).
struct LiveWorkoutReplaceTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private func card(_ live: LiveWorkoutModel, _ id: Exercise.ID) -> ExerciseCard? {
        live.cards.first { $0.card.id == id }?.card
    }

    /// The program's workout with `id` added at its end.
    private func added(_ id: Exercise.ID) throws -> LiveWorkoutModel {
        let (_, live) = try fixture.started()
        live.openAdd()
        live.pickRow(id)
        live.addPicked(next: false)
        return live
    }

    /// While a set of it runs, the added exercise offers no Swap: the timer would be thrown away.
    @Test func anAddedExerciseOffersNoSwapWhileASetOfItRuns() throws {
        let live = try added("copenhagen-plank")
        #expect(card(live, "copenhagen-plank")?.swap == "Swap")
        try fixture.store.startTimer(
            exerciseID: "copenhagen-plank", number: 1, values: SetValues(seconds: 30), at: fixture.clock.now, in: .gmt)
        #expect(card(live, "copenhagen-plank")?.swap == nil)
    }

    /// New exercise made from the sheet of a swap on an added exercise replaces it at once, as from Swap.
    @Test func aNewExerciseMadeFromItReplacesTheAddedOne() throws {
        let live = try added("lat-pulldown")
        live.swapTapped("lat-pulldown")
        var picker = try #require(live.picker)
        picker.search = "Viking Press"
        live.changePicker(picker)
        live.newExerciseTapped()
        try #require(live.newExercise).save()
        let id = try #require(try fixture.store.exercises().added.first { $0.name == "Viking Press" }?.id)

        #expect(live.picker == nil && live.newExercise == nil)
        let ids = live.workout.exercises.map(\.exercise.id)
        #expect(ids.last == id)
        #expect(!ids.contains("lat-pulldown"))
        #expect(live.workout.exercises.last?.replaced == nil)
        #expect(live.openExercise == id)
    }

    /// In a program's workout too, Swap on an added exercise replaces it: the planned ones stay, the new one is
    /// planned as Add plans it (three sets, never done), with no reason and nothing to undo.
    @Test func swapOnAnExerciseAddedToAProgramsWorkoutReplacesIt() throws {
        let (_, live) = try fixture.started()
        live.openAdd()
        live.pickRow("lat-pulldown")
        live.addPicked(next: false)

        live.swapTapped("lat-pulldown")
        #expect(live.picker?.line == "Lat Pulldown (Cable) leaves this workout")
        #expect(live.picker?.takesReason == false)
        live.pickRow("hammer-row")

        let ids = live.workout.exercises.map(\.exercise.id)
        #expect(!ids.contains("lat-pulldown"))
        #expect(ids.last == "hammer-row")
        #expect(live.workout.exercises.last?.rows.count == 3)
        #expect(live.workout.exercises.last?.replaced == nil)
        #expect(card(live, "hammer-row")?.swap == "Swap")
    }

    /// A swap on an added exercise that cannot be written is said, and the workout keeps the first.
    @Test func aSwapOnAnAddedExerciseThatFailsChangesNothing() throws {
        let storage = FailingStorage(fixture.store)
        let (_, live) = try fixture.started(storage)
        live.openAdd()
        live.pickRow("lat-pulldown")
        live.addPicked(next: false)
        live.swapTapped("lat-pulldown")

        storage.failsWrites = true
        live.pickRow("hammer-row")

        #expect(live.failure != nil)
        #expect(live.workout.exercises.map(\.exercise.id).contains("lat-pulldown"))
    }
}
