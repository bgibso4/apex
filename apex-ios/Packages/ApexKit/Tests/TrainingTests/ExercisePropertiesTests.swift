import Testing
import Training

/// Each exercise says how a set is counted and what weight it takes (the catalogue page, 2026-12-22, "Properties":
/// Counted by and Weight replace `takesWeight`, `timing` and `load`; build plan step 1). The table is the list Ben
/// approved (`docs/decisions/2026-12-22-exercise-list/exercises.json`, each existing exercise's `tracking`), with
/// the clock of the two clocked ones and the Easy Run's exception: a planned time and a tick, no clock, until its
/// redesign.
struct ExercisePropertiesTests {
    private static let hold = Exercise.CountedBy.time(clock: .hold)

    private static let table: [Exercise.ID: (Exercise.CountedBy, Exercise.Weight)] = [
        "bench-press": (.reps, .whole),
        "incline-bench-press": (.reps, .whole),
        "incline-db-press": (.reps, .whole),
        "dips": (.reps, .added),
        "plyo-push-up": (.reps, .none),
        "barbell-row": (.reps, .whole),
        "hammer-row": (.reps, .whole),
        "lat-pulldown": (.reps, .whole),
        "weighted-pull-up": (.reps, .added),
        "landmine-explosive-row": (.reps, .whole),
        "kb-swings-heavy": (.reps, .whole),
        "snatch-grip-high-pull": (.reps, .whole),
        "db-hang-high-pull": (.reps, .whole),
        "back-squat": (.reps, .whole),
        "zercher-squat": (.reps, .whole),
        "bulgarian-split-squat": (.reps, .whole),
        "close-stance-smith-squat": (.reps, .whole),
        "cossack-squat": (.reps, .whole),
        "cossack-squat-bw": (.reps, .none),
        "box-jump": (.reps, .none),
        "one-foot-lateral-box-jump": (.reps, .none),
        "step-out-squat": (.reps, .none),
        "trap-bar-squat-to-box-jump": (.reps, .whole),
        "romanian-deadlift": (.reps, .whole),
        "hip-thrust": (.reps, .whole),
        "lying-leg-curl": (.reps, .whole),
        "hip-abduction": (.reps, .whole),
        "hip-adduction": (.reps, .whole),
        "hip-flexor-curl": (.reps, .whole),
        "overhead-press": (.reps, .whole),
        "lateral-raises": (.reps, .whole),
        "face-pulls": (.reps, .whole),
        "db-curls": (.reps, .whole),
        "tricep-pushdown": (.reps, .whole),
        "overhead-tricep-extension": (.reps, .whole),
        "copenhagen-plank": (hold, .none),
        "core-circuit": (.round, .none),
        "landmine-rotation": (.reps, .none),
        "farmers-carry": (.distance, .whole),
        "standing-calf-raises": (.reps, .whole),
        "pogo-hops": (.reps, .none),
        "easy-run": (.time(clock: nil), .none),
        "sprints": (.distance, .none),
        "skierg-intervals": (.distance, .none),
        "hip-mobility-flow": (.time(clock: .work), .none),
        "90-90-hip-ir-lift-off": (.reps, .none),
    ]

    private static var builtIn: [Exercise] {
        let held = Program.builtIn.flatMap { $0.sessions.flatMap(\.exercises) }.map(\.exercise)
        var seen = Set<Exercise.ID>()
        return held.filter { seen.insert($0.id).inserted }
    }

    @Test func theTableHoldsEveryBuiltInExerciseAndNoOther() {
        #expect(Set(Self.builtIn.map(\.id)) == Set(Self.table.keys))
    }

    @Test(arguments: builtIn)
    func eachBuiltInIsCountedAndWeighedAsTheListSays(_ exercise: Exercise) {
        let expected = Self.table[exercise.id]
        #expect(expected?.0 == exercise.countedBy)
        #expect(expected?.1 == exercise.weight)
    }

    @Test func anExerciseWithNothingSaidIsRepsWithNoWeight() {
        let exercise = Exercise(id: "pec-deck", name: "Pec Deck")
        #expect(exercise.countedBy == .reps)
        #expect(exercise.weight == .none)
    }

    @Test(arguments: [(Exercise.Weight.none, false), (.whole, true), (.added, true)])
    func itTakesAWeightUnlessItsWeightIsNone(_ weight: Exercise.Weight, _ takes: Bool) {
        #expect(Exercise(id: "x", name: "X", weight: weight).takesWeight == takes)
    }

    @Test func onlyATimeWithAClockRunsTheClock() {
        #expect(Exercise(id: "x", name: "X", countedBy: Self.hold).timing == .hold)
        #expect(Exercise(id: "x", name: "X", countedBy: .time(clock: .work)).timing == .work)
        #expect(Exercise.easyRun.timing == nil)
        #expect(Exercise(id: "x", name: "X", countedBy: .distance).timing == nil)
        #expect(Exercise(id: "x", name: "X").timing == nil)
    }

    @Test func editingABuiltInKeepsHowItIsCountedAndWeighed() {
        let id = Exercise.copenhagenPlank.id
        let catalog = ExerciseCatalog(
            programs: Program.builtIn, stored: StoredExercises(edited: [id: ExerciseFields(name: "Side Plank")]))
        #expect(catalog.exercise(id)?.countedBy == Self.hold)
        #expect(catalog.exercise(id)?.weight == Exercise.Weight.none)
    }

    /// Ben's own Counted by and Weight, once Edit exercise has them, win over the library (the catalogue page,
    /// "Properties": "Ben's value wins over the library").
    @Test func anEditsOwnCountingAndWeightWin() {
        let id = Exercise.copenhagenPlank.id
        let fields = ExerciseFields(name: "Side Plank", countedBy: .reps, weight: .added)
        let catalog = ExerciseCatalog(programs: Program.builtIn, stored: StoredExercises(edited: [id: fields]))
        #expect(catalog.exercise(id)?.countedBy == .reps)
        #expect(catalog.exercise(id)?.weight == .added)
    }

    /// One Ben added has no library behind it: until he picks, it is counted by reps and takes a weight unless it
    /// is Bodyweight, as it did before the store kept either (build plan step 2).
    @Test(arguments: [(Equipment?.none, Exercise.Weight.whole), (.barbell, .whole), (.bodyweight, .none)])
    func oneAddedWithoutAPickIsRepsAndWeighedUnlessBodyweight(_ equipment: Equipment?, _ weight: Exercise.Weight) {
        let fields = ExerciseFields(name: "Sled Push", equipment: equipment)
        #expect(fields.addedCountedBy == .reps)
        #expect(fields.addedWeight == weight)
    }

    @Test func oneAddedKeepsItsPicks() {
        let fields = ExerciseFields(
            name: "Sled Push", equipment: .bodyweight, countedBy: .distance, weight: .added)
        #expect(fields.addedCountedBy == .distance)
        #expect(fields.addedWeight == .added)
    }
}
