import Core
import Foundation
import Store
import Testing
import Training

/// Edit exercise and Resources: a built-in exercise's edit kept under its id, an added one's in its own row, and
/// an exercise's links in the order they were added.
struct ExerciseEditStoreTests {
    private let squat = ExerciseFields(
        name: "High-Bar Squat",
        muscles: [.quads, .glutes],
        equipment: .barbell,
        liftType: .accessory,
        progressionStep: 10,
        note: " Heels up "
    )

    @Test func aBuiltInExercisesEditIsReadBackUnderItsID() throws {
        let store = try Store(.inMemory)
        try store.edit("back-squat", to: squat)
        let edited = try store.exercises().edited
        let kept = ExerciseFields(
            name: "High-Bar Squat",
            muscles: [.quads, .glutes],
            equipment: .barbell,
            liftType: .accessory,
            progressionStep: 10,
            note: "Heels up"
        )
        #expect(edited["back-squat"] == kept)
        #expect(try store.exercises().added.isEmpty)
    }

    @Test func editingABuiltInAgainReplacesTheWholeEdit() throws {
        let store = try Store(.inMemory)
        try store.edit("back-squat", to: squat)
        try store.edit("back-squat", to: ExerciseFields(name: "Back Squat", muscles: [.quads], note: "  "))
        #expect(try store.exercises().edited["back-squat"] == ExerciseFields(name: "Back Squat", muscles: [.quads]))
    }

    @Test func anAddedExerciseIsEditedInItsOwnRow() throws {
        let store = try Store(.inMemory)
        let id = try store.add(ExerciseFields(name: "Pec Deck", muscles: [.chest]))
        try store.edit(id, to: ExerciseFields(name: "Pec Fly", muscles: [.frontDelts], equipment: .cable))
        let stored = try store.exercises()
        #expect(stored.edited.isEmpty)
        let added = try #require(stored.added.first)
        #expect(
            added.id == id && added.name == "Pec Fly" && added.muscles == [.frontDelts] && added.equipment == .cable)
    }

    /// An edit that picks neither keeps none, "as the library says"; one that picks keeps its picks (step 2).
    @Test func aBuiltInsEditKeepsItsCountingAndWeightOnlyWhenPicked() throws {
        let store = try Store(.inMemory)
        try store.edit("back-squat", to: squat)
        let picked = ExerciseFields(name: "Rower", countedBy: .time(clock: .work), weight: Exercise.Weight.none)
        try store.edit("rower", to: picked)
        let edited = try store.exercises().edited
        #expect(edited["back-squat"]?.countedBy == nil)
        #expect(edited["back-squat"]?.weight == nil)
        #expect(edited["rower"] == picked)
    }

    @Test func aTimedExercisesStepOfFifteenSecondsIsKept() throws {
        let store = try Store(.inMemory)
        try store.edit("copenhagen-plank", to: ExerciseFields(name: "Copenhagen Plank", progressionStep: 15))
        #expect(try store.exercises().edited["copenhagen-plank"]?.progressionStep == 15)
    }

    @Test func aNameOfOnlySpacesIsRefusedAndNothingIsWritten() throws {
        let store = try Store(.inMemory)
        #expect(throws: (any Error).self) { try store.edit("back-squat", to: ExerciseFields(name: "  ")) }
        #expect(try store.exercises().edited.isEmpty)
    }

    /// A store whose clock moves a second at each reading: links are in the order of their moments.
    private func ticking() throws -> Store {
        let clock = try Clock((10...59).map { "2026-08-20T14:03:\($0).000Z" })
        return try Store(.inMemory, now: { clock.now() })
    }

    @Test func linksAreReadInTheOrderTheyWereAddedForTheirExerciseOnly() throws {
        let store = try ticking()
        try store.addLink(to: "back-squat", address: "https://youtu.be/a", title: "YouTube video")
        try store.addLink(to: "bench-press", address: "https://example.com", title: "example.com")
        try store.addLink(to: "back-squat", address: "https://www.instagram.com/reel/b", title: "Instagram reel")
        #expect(try store.links(of: "back-squat").map(\.title) == ["YouTube video", "Instagram reel"])
    }

    @Test func aLinkIsEditedRemovedAndRestoredInItsPlace() throws {
        let store = try ticking()
        try store.addLink(to: "back-squat", address: "https://a.com", title: "a.com")
        try store.addLink(to: "back-squat", address: "https://b.com", title: "b.com")
        let first = try #require(try store.links(of: "back-squat").first)
        try store.editLink(first.id, address: "https://c.com", title: " Cues ")
        #expect(try store.links(of: "back-squat").first?.title == "Cues")
        let edited = try #require(try store.links(of: "back-squat").first)
        try store.removeLink(edited.id)
        #expect(try store.links(of: "back-squat").map(\.title) == ["b.com"])
        try store.restoreLink(edited)
        #expect(try store.links(of: "back-squat").map(\.title) == ["Cues", "b.com"])
    }
}
