import Testing

@testable import Training

/// Every id of the old app's library lands on a built-in exercise (the catalogue page, "A rename changes the name,
/// never the id"): without its mapping a renamed one (Pec Dec, now Pec Deck) would come in twice, once as the
/// built-in and once added by the import. Agility Drills alone has no home in the library, and comes over added.
struct OldAppLibraryIDsTests {
    private static let leftOut: Set<String> = ["agility_drills"]

    @Test func theOldLibraryHasItsHundredAndSixteen() {
        #expect(OldAppLibrary.exercises.count == 116)
    }

    @Test func everyOldIDButTheLeftOutIsMappedToABuiltIn() {
        let library = Set(ExerciseLibrary.all.map(\.id))
        let unmapped = OldAppLibrary.exercises.map(\.id).filter { oldID in
            OldIDs.exercises[oldID].map { !library.contains($0) } ?? true
        }
        #expect(Set(unmapped) == Self.leftOut)
    }

    /// The import over the whole old library adds only what has no home: nothing comes in twice.
    @Test func importingTheOldLibraryAddsOnlyTheLeftOut() {
        let rows = OldAppLibrary.exercises.map {
            OldRecords.LibraryExercise(id: $0.id, name: $0.name, type: "accessory", muscleGroups: "[]")
        }
        var exercises = OldExercises(library: rows, programs: Program.builtIn) { "new" }
        for row in rows { _ = exercises.id(of: row.id) }
        #expect(exercises.made.map(\.fields.name) == ["Agility Drills"])
    }
}
