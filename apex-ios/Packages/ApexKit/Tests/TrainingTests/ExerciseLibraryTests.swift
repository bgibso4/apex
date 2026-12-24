import Foundation
import Testing
import Training

/// The library of 171 built-in exercises (the catalogue page, 2026-12-22, option A, build plan step 4): the list Ben
/// approved (`docs/decisions/2026-12-22-exercise-list/exercises.json`), read here as it is committed, so the library
/// and the list cannot drift apart.
struct ExerciseLibraryTests {
    /// One exercise of the approved list: the fields this test checks.
    private struct Listed: Decodable {
        let name: String
        let proposedName: String?
        let status: String
        let group: String
        let id: String?
        let equipment: String
        let tracking: String
        let liftType: String?
        let sheetNames: [String]

        /// Its name once the list's renames are made.
        var finalName: String { proposedName ?? name }
    }

    private struct List: Decodable {
        let groups: [String]
        let exercises: [Listed]
    }

    private static let listed: [Listed] = {
        let iosRoot = (1...5).reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent() }
        let url = iosRoot.appending(path: "docs/decisions/2026-12-22-exercise-list/exercises.json")
        // try?: a list that cannot be read is empty, which `itHoldsTheApprovedListGroupByGroup` fails on.
        guard let list = try? JSONDecoder().decode(List.self, from: Data(contentsOf: url)) else { return [] }
        // The list runs the 46, then the sheet's, then the proposed, each by group; the library runs group by group.
        return list.exercises.enumerated().sorted {
            let groups = (list.groups.firstIndex(of: $0.element.group), list.groups.firstIndex(of: $1.element.group))
            return groups.0 == groups.1 ? $0.offset < $1.offset : (groups.0 ?? 0) < (groups.1 ?? 0)
        }.map(\.element)
    }()

    private static let library = ExerciseLibrary.all

    private func exercise(_ name: String) throws -> Exercise {
        try #require(Self.library.first { $0.name == name })
    }

    @Test func itHoldsTheApprovedListGroupByGroup() {
        #expect(Self.library.map(\.name) == Self.listed.map(\.finalName))
        #expect(Self.library.count == 171)
    }

    @Test func everyIDIsItsOwn() {
        #expect(Set(Self.library.map(\.id)).count == Self.library.count)
    }

    /// Ids never change (the catalogue page, "A rename changes the name, never the id"): the 46 keep theirs under
    /// their new names, and each new one takes its name in lowercase with hyphens.
    @Test func theExistingKeepTheirIDsAndTheNewTakeTheirNames() {
        for (exercise, listed) in zip(Self.library, Self.listed) {
            if let id = listed.id {
                #expect(exercise.id == id)
            } else {
                let slug = exercise.name.lowercased().replacingOccurrences(of: "'", with: "")
                    .split { !$0.isLetter && !$0.isNumber }.joined(separator: "-")
                #expect(exercise.id == slug)
            }
        }
        #expect(Self.listed.filter { $0.status == "existing" }.count == 46)
    }

    @Test func theSixteenRenamesAreMade() throws {
        let renamed = Self.listed.filter { $0.status == "existing" && $0.proposedName != nil }
        #expect(renamed.count == 16)
        let dbCurls = try exercise("Bicep Curl (Dumbbell)")
        #expect(dbCurls.id == "db-curls")
        #expect(!Self.library.contains { $0.name == "DB Curls" })
    }

    /// Every exercise the app's programs hold is the library's, as the library writes it.
    @Test func everyExerciseOfThePrograms() {
        let held = Program.builtIn.flatMap { $0.sessions.flatMap(\.exercises) }.map(\.exercise)
        #expect(!held.isEmpty)
        #expect(held.allSatisfy { Self.library.contains($0) })
    }

    /// How each is counted and its weight, as the list's `tracking` says. Time or distance is Distance (pick 4:
    /// bike, rower and air bike start as Distance).
    @Test func eachIsCountedAndWeighedAsTheListSays() {
        let expected: [String: (Exercise.CountedBy?, Exercise.Weight)] = [
            "weight-reps": (.reps, .whole), "reps": (.reps, .none), "added-weight-reps": (.reps, .added),
            "time": (nil, .none), "weight-distance": (.distance, .whole), "distance": (.distance, .none),
            "time-distance": (.distance, .none), "round": (.round, .none),
        ]
        for (exercise, listed) in zip(Self.library, Self.listed) {
            let (countedBy, weight) = expected[listed.tracking] ?? (.reps, .none)
            if let countedBy {
                #expect(exercise.countedBy == countedBy, "\(exercise.name)")
            } else if case .time = exercise.countedBy {
            } else {
                Issue.record("\(exercise.name) is not counted by time")
            }
            #expect(exercise.weight == weight, "\(exercise.name)")
        }
    }

    /// Equipment is the list's unless the list filed it under Other or Machine for want of a word (the catalogue
    /// page, "Equipment": all 22 now have one, as the dip and the weighted pull-up are Bodyweight with weight added).
    @Test func equipmentIsTheListsUnlessItWantedAWord() {
        for (exercise, listed) in zip(Self.library, Self.listed) where !["other", "machine"].contains(listed.equipment)
        {
            #expect(exercise.equipment?.rawValue == listed.equipment, "\(exercise.name)")
        }
    }

    @Test func sevenOfTheFortySixChangeEquipment() {
        #expect(Exercise.dips.equipment == .bodyweight)
        #expect(Exercise.weightedPullUp.equipment == .bodyweight)
        #expect(Exercise.landmineExplosiveRow.equipment == .landmine)
        #expect(Exercise.landmineRotation.equipment == .landmine)
        #expect(Exercise.trapBarSquatToBoxJump.equipment == .trapBar)
        #expect(Exercise.closeStanceSmithSquat.equipment == .smithMachine)
        #expect(Exercise.skiErgIntervals.equipment == .cardioMachine)
        #expect(Exercise.landmineRotation.muscles == [.core, .obliques])
    }

    /// Ben's picks (2026-12-23): Neck under Back; Glute Medius Raise a side-lying leg raise for the glutes; Rotator
    /// Cuff (Luke) rotator cuff work; Fixed-Elbow Curl the biceps; Obliques under Core.
    @Test func hisPicksForTheUnclearOnes() throws {
        #expect(try exercise("Neck-Fixed Twist").bodyParts == [.back])
        #expect(try exercise("Glute Medius Raise").muscles == [.glutes])
        #expect(try exercise("Rotator Cuff (Luke)").bodyParts == [.shoulders])
        #expect(try exercise("Fixed-Elbow Curl").muscles == [.biceps])
        #expect(try exercise("Side Plank").bodyParts == [.core])
    }

    /// Deadlift is a main lift though no program holds it ("yes it should be a main lift").
    @Test func deadliftIsAMainLift() throws {
        let deadlift = try exercise("Deadlift")
        #expect(ExerciseCatalog(programs: Program.builtIn, stored: StoredExercises()).isMainLift(deadlift))
        #expect(Self.listed.filter { $0.liftType == "main-lift" }.map(\.finalName) == ["Deadlift"])
    }

    @Test func theTimedHoldAndTheTimedWorkRunTheClock() throws {
        #expect(try exercise("Plank").timing == .hold)
        #expect(try exercise("Stair Climber").timing == .work)
        #expect(try exercise("Rowing Machine").countedBy == .distance)
    }

    /// Each name of Ben's pre-app sheet stays in data, to the exercise it became, for the sheet's import.
    @Test func everySheetNameNamesItsExercise() {
        for (exercise, listed) in zip(Self.library, Self.listed) {
            for name in listed.sheetNames {
                #expect(ExerciseLibrary.sheetNames[name] == exercise.id, "\(name)")
            }
        }
        #expect(ExerciseLibrary.sheetNames.count == Set(Self.listed.flatMap(\.sheetNames)).count)
    }

    @Test func theCatalogueHoldsTheWholeLibrary() {
        let catalog = ExerciseCatalog(programs: Program.builtIn, stored: StoredExercises())
        #expect(catalog.exercises.map(\.id) == Self.library.map(\.id))
        #expect(catalog.library("pec-deck")?.name == "Pec Deck")
    }

    /// Ben's own name wins over the library's rename.
    @Test func hisEditedNameWinsOverTheLibrarys() {
        let catalog = ExerciseCatalog(
            programs: Program.builtIn,
            stored: StoredExercises(edited: ["db-curls": ExerciseFields(name: "Curls", weight: .whole)]))
        #expect(catalog.exercise("db-curls")?.name == "Curls")
    }
}
