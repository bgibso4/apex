import Testing
import Training

/// All exercises' Equipment filter needs every built-in exercise tagged with what it is done with, by hand, as its
/// muscles are (plan 2026-12-02-all-exercises, rule 6).
struct EquipmentTests {
    private let exercises = Program.builtIn.flatMap { $0.sessions.flatMap(\.exercises).map(\.exercise) }

    @Test func theEquipmentIsTheDemosInItsOrder() {
        #expect(
            Equipment.allCases.map(\.name) == [
                "Barbell", "Dumbbell", "Cable", "Machine", "Bodyweight", "Kettlebell", "Other",
            ])
    }

    @Test func everyBuiltInExerciseHasItsEquipment() {
        #expect(exercises.filter { $0.equipment == nil }.map(\.id).isEmpty)
    }

    @Test func theMainLiftsAreBarbellLifts() {
        #expect(Exercise.backSquat.equipment == .barbell)
        #expect(Exercise.weightedPullUp.equipment == .other)
        #expect(Exercise.facePulls.equipment == .cable)
    }
}
