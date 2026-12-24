import Core
import Testing
import Training

/// Every exercise the app knows: the built-in ones its programs hold and the ones Ben added, each archived or not,
/// and which are main lifts (plan 2026-12-02-all-exercises, rules 1, 2 and 7).
struct ExerciseCatalogTests {
    private let programs = Program.builtIn
    private let day = Day(iso: "2026-07-02")

    private func added(_ name: String, id: String, liftType: LiftType = .automatic) -> Exercise {
        Exercise(id: id, name: name, liftType: liftType)
    }

    @Test func itHoldsTheLibraryAndEveryExerciseOfTheProgramsOnceAndEveryAddedOne() {
        let catalog = ExerciseCatalog(
            programs: programs, stored: StoredExercises(added: [added("Zottman Curl", id: "a")]))
        let builtIn = Set(programs.flatMap { $0.sessions.flatMap(\.exercises).map(\.exercise.id) })
        #expect(builtIn.isSubset(of: ExerciseLibrary.all.map(\.id)))
        #expect(catalog.exercises.map(\.id) == ExerciseLibrary.all.map(\.id) + ["a"])
    }

    @Test func anArchivedExerciseIsKeptButNotActive() throws {
        let day = try #require(day)
        let catalog = ExerciseCatalog(
            programs: programs,
            stored: StoredExercises(added: [added("Pec Deck", id: "a")], archived: ["a": day, "back-squat": day]))
        #expect(catalog.archivedOn("a") == day)
        #expect(catalog.archivedOn("bench-press") == nil)
        let active = catalog.exercises.filter { catalog.archivedOn($0.id) == nil }
        #expect(!active.contains { $0.id == "a" || $0.id == "back-squat" })
        #expect(active.count == catalog.exercises.count - 2)
    }

    @Test func anArchiveOfAnExerciseThisBuildLacksIsIgnored() throws {
        let catalog = ExerciseCatalog(
            programs: programs, stored: StoredExercises(archived: ["gone": try #require(day)]))
        #expect(catalog.exercises.allSatisfy { catalog.archivedOn($0.id) == nil })
    }

    @Test func aBuiltInIsAMainLiftWhenAProgramHasItAsOne() {
        let catalog = ExerciseCatalog(programs: programs, stored: StoredExercises())
        #expect(catalog.isMainLift(.backSquat))
        #expect(!catalog.isMainLift(.facePulls))
    }

    @Test func anAddedOneIsWhatItsFormSaidAndAutomaticIsAnAccessory() {
        let catalog = ExerciseCatalog(programs: programs, stored: StoredExercises())
        #expect(catalog.isMainLift(added("Pin Squat", id: "a", liftType: .mainLift)))
        #expect(!catalog.isMainLift(added("Pin Squat", id: "a", liftType: .accessory)))
        #expect(!catalog.isMainLift(added("Pin Squat", id: "a", liftType: .automatic)))
    }
}

/// Ben's edits of built-in exercises, laid over the programs by the catalog alone (plan 2026-12-02-exercise-detail,
/// PR 5).
struct ExerciseCatalogEditTests {
    private let edit = ExerciseFields(
        name: "High-Bar Squat",
        muscles: [.quads],
        equipment: .barbell,
        liftType: .accessory,
        progressionStep: 10,
        note: "Heels up"
    )

    @Test func anEditIsLaidOverEverySessionAndMainLiftOfThePrograms() throws {
        let catalog = ExerciseCatalog(programs: Program.builtIn, stored: StoredExercises(edited: ["back-squat": edit]))
        let held = catalog.programs.flatMap { $0.sessions.flatMap(\.exercises) }.map(\.exercise)
        let squats =
            held.filter { $0.id == "back-squat" }
            + catalog.programs.flatMap(\.mainLifts).map(\.lift)
            .filter { $0.id == "back-squat" }
        #expect(!squats.isEmpty)
        #expect(squats.allSatisfy { $0.name == "High-Bar Squat" && $0.note == "Heels up" && $0.progressionStep == 10 })
        #expect(squats.allSatisfy { $0.takesWeight == Exercise.backSquat.takesWeight })
        let squat = try #require(catalog.exercise("back-squat"))
        #expect(squat.muscles == [.quads] && squat.equipment == .barbell)
        #expect(catalog.exercise("bench-press")?.name == Exercise.benchPress.name)
    }

    /// Automatic is what the program on says, when it holds the exercise, and names it; else any program decides.
    @Test func automaticIsDecidedByTheProgramOnWhenItHoldsTheExercise() throws {
        let catalog = ExerciseCatalog(programs: Program.builtIn, stored: StoredExercises())
        let pillars = try #require(Program.builtIn.first { $0.id == "pillars" })
        let onPillars = catalog.automatic("back-squat", on: pillars)
        #expect(onPillars.isMainLift && onPillars.decidedBy?.id == "pillars")
        let anywhere = catalog.automatic("back-squat", on: nil)
        #expect(anywhere.isMainLift && anywhere.decidedBy == nil)
    }

    @Test func whatTheProgramAsksStaysAsWritten() {
        let catalog = ExerciseCatalog(programs: Program.builtIn, stored: StoredExercises(edited: ["back-squat": edit]))
        for (edited, written) in zip(catalog.programs, Program.builtIn) {
            #expect(edited.sessions.map(\.id) == written.sessions.map(\.id))
            #expect(
                edited.sessions.map { $0.exercises.map(\.plan) } == written.sessions.map { $0.exercises.map(\.plan) })
            #expect(edited.mainLifts.map(\.weeks) == written.mainLifts.map(\.weeks))
            #expect(edited.accessoryCount == written.accessoryCount)
        }
    }

    @Test func liftTypeOverridesTheProgramAndAutomaticFollowsTheOneOn() throws {
        let pillars = try #require(Program.builtIn.first { $0.id == "pillars" })
        let catalog = ExerciseCatalog(programs: Program.builtIn, stored: StoredExercises(edited: ["back-squat": edit]))
        #expect(!catalog.isMainLift(try #require(catalog.exercise("back-squat")), on: pillars))
        let plain = ExerciseCatalog(programs: Program.builtIn, stored: StoredExercises())
        #expect(plain.isMainLift(.backSquat, on: pillars))
        #expect(!plain.isMainLift(.facePulls, on: pillars))
    }
}
