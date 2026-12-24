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

    /// The six his file logged that the import once added (the old-data answer, 2026-12-23), each to the built-in Ben
    /// ruled it is. `custom_exercise` is his own old exercise, not the library's: an id made from its name.
    @Test func hisSixOnceAddedAreTheBuiltInsHeRuled() {
        let ruled: [String: Exercise.ID] = [
            "leg_extension": "leg-extension", "jump_lunges": "jump-lunge",
            "lat_pulldowns_machine": "lat-pulldown-machine",
            "custom_exercise": "hip-adduction", "tricep_dips": "dips", "curls": "db-curls",
        ]
        let library = Set(ExerciseLibrary.all.map(\.id))
        for (oldID, id) in ruled {
            #expect(OldIDs.exercises[oldID] == id, "\(oldID)")
            #expect(library.contains(id), "\(id)")
        }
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
