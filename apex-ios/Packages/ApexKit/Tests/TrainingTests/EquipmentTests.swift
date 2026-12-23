import Testing
import Training

/// All exercises' Equipment filter needs every built-in exercise tagged with what it is done with, by hand, as its
/// muscles are (plan 2026-12-02-all-exercises, rule 6).
struct EquipmentTests {
    private let exercises = Program.builtIn.flatMap { $0.sessions.flatMap(\.exercises).map(\.exercise) }

    /// The demo's seven and the catalogue's eight (the catalogue page, 2026-12-22, "Properties": "Added: Smith
    /// machine · Trap bar · EZ bar · Landmine · Sled · Medicine ball · Band · Cardio machine"), Other last.
    @Test func theEquipmentIsTheCataloguesInItsOrder() {
        #expect(
            Equipment.allCases.map(\.name) == [
                "Barbell", "Dumbbell", "Cable", "Machine", "Bodyweight", "Kettlebell", "Smith machine", "Trap bar",
                "EZ bar", "Landmine", "Sled", "Medicine ball", "Band", "Cardio machine", "Other",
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

    /// Ben, 2026-12-03 (decisions page, card 29; issue 239, item 6): Dips take weight, so they are no longer
    /// "Bodyweight": Other, as Weighted Pull-up's is. They leave the Bodyweight filter (NEEDS BEN).
    @Test func dipsTakeWeightAndAreNotBodyweight() {
        #expect(Exercise.dips.takesWeight)
        #expect(Exercise.dips.equipment == .other)
    }
}
