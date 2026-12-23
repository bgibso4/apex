import Core
import Foundation
import Store
import Testing
import Training

/// What All exercises reads and writes: the exercises Ben added, with what he chose, and the archived ones, built-in
/// or added, with the day each was archived.
struct ExerciseStoreTests {
    private let july2 = Day(iso: "2026-07-02")

    @Test func withNothingWrittenThereIsNothingAddedOrArchived() throws {
        #expect(try Store(.inMemory).exercises() == StoredExercises())
    }

    @Test func everyMuscleTheAppHasIsKeptAndReadBack() throws {
        let store = try Store(.inMemory)
        try store.add(ExerciseFields(name: "Everything", muscles: Set(Muscle.allCases)))
        #expect(try store.exercises().added.first?.muscles == Set(Muscle.allCases))
    }

    @Test func anAddedExerciseIsReadBackWithEverythingChosen() throws {
        let store = try Store(.inMemory)
        let id = try store.add(
            ExerciseFields(
                name: " Pec Deck ",
                muscles: [.chest, .frontDelts],
                equipment: .machine,
                liftType: .accessory,
                progressionStep: 2.5,
                note: "Seat at 4"
            ))
        #expect(UUID(uuidString: id) != nil && id == id.lowercased())
        let added = try #require(try store.exercises().added.first)
        #expect(added.id == id)
        #expect(added.name == "Pec Deck")
        #expect(added.muscles == [.chest, .frontDelts])
        #expect(added.equipment == .machine)
        #expect(added.liftType == .accessory)
        #expect(added.progressionStep == 2.5)
        #expect(added.note == "Seat at 4")
        #expect(added.weight == .whole)
        #expect(added.countedBy == .reps)
    }

    @Test func aBodyweightExerciseTakesNoWeightAndABlankNoteIsNone() throws {
        let store = try Store(.inMemory)
        try store.add(ExerciseFields(name: "Nordic Curl", equipment: .bodyweight, note: "  "))
        let added = try #require(try store.exercises().added.first)
        #expect(added.weight == Exercise.Weight.none)
        #expect(added.countedBy == .reps)
        #expect(added.note == nil)
        #expect(added.liftType == .automatic)
        #expect(added.equipment == .bodyweight)
    }

    /// Every equipment the app has, the catalogue's eight among them (migration `v29`), is kept and read back.
    @Test func everyEquipmentTheAppHasIsKeptAndReadBack() throws {
        let store = try Store(.inMemory)
        for equipment in Equipment.allCases {
            try store.add(ExerciseFields(name: "\(equipment)", equipment: equipment))
        }
        #expect(Set(try store.exercises().added.compactMap(\.equipment)) == Set(Equipment.allCases))
    }

    /// How a set is counted and its weight, once New exercise picks them, are kept as picked (build plan step 2).
    @Test(arguments: [
        Exercise.CountedBy.reps, .time(clock: .hold), .time(clock: .work), .time(clock: nil), .distance, .round,
    ])
    func anAddedExercisesCountingIsKept(_ countedBy: Exercise.CountedBy) throws {
        let store = try Store(.inMemory)
        try store.add(ExerciseFields(name: "Sled Push", equipment: .sled, countedBy: countedBy, weight: .added))
        let added = try #require(try store.exercises().added.first)
        #expect(added.countedBy == countedBy)
        #expect(added.weight == .added)
    }

    /// Until Edit exercise has the rows, an added exercise's weight follows its equipment, as it always has.
    @Test func editingAnAddedExerciseToBodyweightTakesItsWeightAway() throws {
        let store = try Store(.inMemory)
        let id = try store.add(ExerciseFields(name: "Dip", equipment: .other))
        try store.edit(id, to: ExerciseFields(name: "Dip", equipment: .bodyweight))
        #expect(try store.exercises().added.first?.weight == Exercise.Weight.none)
    }

    @Test func addedExercisesAreReadByNameIgnoringCase() throws {
        let store = try Store(.inMemory)
        for name in ["pec deck", "Ab Wheel", "Leg Press"] { try store.add(ExerciseFields(name: name)) }
        #expect(try store.exercises().added.map(\.name) == ["Ab Wheel", "Leg Press", "pec deck"])
    }

    @Test func aNameOfOnlySpacesOrAStepOffTheListWritesNothing() throws {
        let store = try Store(.inMemory)
        #expect(throws: (any Error).self) { try store.add(ExerciseFields(name: "  ")) }
        #expect(throws: (any Error).self) { try store.add(ExerciseFields(name: "Pec Deck", progressionStep: 3)) }
        #expect(try store.exercises().added.isEmpty)
    }

    @Test func archivingKeepsTheDayAndUnarchivingTakesItAway() throws {
        let store = try Store(.inMemory)
        let day = try #require(july2)
        let added = try store.add(ExerciseFields(name: "Pec Deck"))
        try store.archive("back-squat", on: day)
        try store.archive(added, on: day)
        #expect(try store.exercises().archived == ["back-squat": day, added: day])
        try store.unarchive("back-squat")
        #expect(try store.exercises().archived == [added: day])
        try store.unarchive("back-squat")
        #expect(try store.exercises().archived == [added: day])
    }

    @Test func archivingTwiceKeepsTheFirstDay() throws {
        let store = try Store(.inMemory)
        let day = try #require(july2)
        try store.archive("back-squat", on: day)
        try store.archive("back-squat", on: day.adding(days: 3))
        #expect(try store.exercises().archived == ["back-squat": day])
    }
}
