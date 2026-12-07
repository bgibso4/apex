import Testing
import Training

/// Which exercises carry an added load, the plate on a body that is the rest of the weight (Ben, 2026-12-05,
/// issue 375: "Weighted pull-up, planned load: Added weight, +29 lb"). What is stored does not change: a set of
/// one keeps the plate's pounds.
struct ExerciseLoadTests {
    @Test func aWeightedPullUpAndDipsCarryAnAddedLoad() {
        #expect(Exercise.weightedPullUp.load == .added)
        #expect(Exercise.dips.load == .added)
    }

    @Test func everyOtherBuiltInExerciseCarriesItsTotal() {
        let others = Program.builtIn.flatMap { $0.sessions.flatMap(\.exercises) }.map(\.exercise)
            .filter { ![Exercise.weightedPullUp.id, Exercise.dips.id].contains($0.id) }
        #expect(!others.isEmpty)
        #expect(others.allSatisfy { $0.load == .total })
    }

    @Test func anExerciseWithNoLoadSaidCarriesItsTotal() {
        #expect(Exercise(id: "pec-deck", name: "Pec Deck", takesWeight: true).load == .total)
    }

    @Test func editingAnExerciseKeepsItsLoad() {
        let id = Exercise.weightedPullUp.id
        let catalog = ExerciseCatalog(
            programs: Program.builtIn, stored: StoredExercises(edited: [id: ExerciseFields(name: "Belt Pull-up")]))
        #expect(catalog.exercise(id)?.name == "Belt Pull-up")
        #expect(catalog.exercise(id)?.load == .added)
    }
}
