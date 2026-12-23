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
