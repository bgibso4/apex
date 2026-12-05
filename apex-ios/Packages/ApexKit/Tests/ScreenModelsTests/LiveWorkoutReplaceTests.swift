import ScreenModels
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

    /// In a program's workout too, Swap on an added exercise replaces it: the planned ones stay, the new one is
    /// planned as Add plans it (three sets, never done), with no reason and nothing to undo.
    @Test func swapOnAnExerciseAddedToAProgramsWorkoutReplacesIt() throws {
        let (_, live) = try fixture.started()
        live.openAdd()
        live.pickRow("lat-pulldown")
        live.addPicked(next: false)

        live.swapTapped("lat-pulldown")
        #expect(live.picker?.line == "Lat Pulldown leaves this workout")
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
