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

    @Test func itHoldsEveryExerciseOfTheProgramsOnceAndEveryAddedOne() {
        let catalog = ExerciseCatalog(
            programs: programs, stored: StoredExercises(added: [added("Pec Deck", id: "a")]))
        let builtIn = Set(programs.flatMap { $0.sessions.flatMap(\.exercises).map(\.exercise.id) })
        #expect(catalog.exercises.count == builtIn.count + 1)
        #expect(Set(catalog.exercises.map(\.id)) == builtIn.union(["a"]))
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
