import Core

/// Every exercise the app knows: each of the library's (code, `ExerciseLibrary`) and of the app's programs, once, and
/// each one Ben added (storage), with the day each archived one was archived (plan 2026-12-02-all-exercises, rules 1,
/// 2 and 7), and each built-in one as Ben edited it (plan 2026-12-02-exercise-detail, PR 5). It is the one place an edit is laid
/// over the programs: everything that names or classifies an exercise reads `programs` or `exercises` from here.
/// An archived exercise keeps its history; it is only left out of what lists exercises to pick or browse
/// (`archivedOn(_:)` is nil for the rest).
public struct ExerciseCatalog: Equatable, Sendable {
    /// The app's programs with every exercise as Ben edited it.
    public let programs: [Program]
    /// The built-in exercises, edited: the library's in its order, then any a program holds that it lacks (a test's
    /// own program); then the added ones.
    public let exercises: [Exercise]
    private let archived: [Exercise.ID: Day]
    /// Each built-in exercise as the app's code writes it, before Ben's edit.
    private let library: [Exercise.ID: Exercise]
    /// Each built-in exercise Ben edited, as he saved it: what he picked of how it is counted and its weight.
    private let edited: [Exercise.ID: ExerciseFields]

    /// The app's programs and the library as the code writes them, with nothing Ben added or edited: what a
    /// screen not handed the app's catalogue reads.
    public static let unedited = Self(programs: Program.builtIn, stored: StoredExercises())

    public init(programs: [Program], stored: StoredExercises) {
        self.programs = programs.map { program in
            program.replacingExercises { exercise in stored.edited[exercise.id].map(exercise.edited(by:)) ?? exercise }
        }
        let held = programs.flatMap { $0.sessions.flatMap(\.exercises) }.map(\.exercise)
        var seen = Set<Exercise.ID>()
        let written = (ExerciseLibrary.all + held).filter { seen.insert($0.id).inserted }
        exercises =
            written.map { exercise in stored.edited[exercise.id].map(exercise.edited(by:)) ?? exercise }
            + stored.added.filter { seen.insert($0.id).inserted }
        archived = stored.archived
        library = Dictionary(uniqueKeysWithValues: written.map { ($0.id, $0) })
        edited = stored.edited
    }

    /// The built-in exercise `id` as the app's code writes it, before Ben's edit: what Edit exercise's Counted by
    /// and Weight say until he picks. Nil for one he added, which has no library behind it.
    public func library(_ id: Exercise.ID) -> Exercise? { library[id] }

    /// What Edit exercise opens on for `exercise`: one Ben added says how it is counted and its weight, so a save
    /// keeps them; a built-in says only what he picked of those two, nil where the library speaks (the catalogue
    /// page, 2026-12-22: "On a built-in they start empty").
    public func fields(of exercise: Exercise) -> ExerciseFields {
        guard library[exercise.id] != nil else { return exercise.fields }
        let picks = edited[exercise.id]
        return exercise.fields(countedBy: picks?.countedBy, weight: picks?.weight)
    }

    /// The exercise `id` as it is now: nil for one the app does not know.
    public func exercise(_ id: Exercise.ID) -> Exercise? { exercises.first { $0.id == id } }

    /// The day `id` was archived; nil while it is not.
    public func archivedOn(_ id: Exercise.ID) -> Day? { archived[id] }

    /// Lift type (exercise turns 36b and 37a; plan rule 3): Main lift or Accessory, whatever the program; Automatic
    /// follows `program` (the one the app is on) when it holds the exercise, else a main lift when any of the
    /// app's programs has it as one (an added one is in none, so an accessory).
    public func isMainLift(_ exercise: Exercise, on program: Program? = nil) -> Bool {
        switch exercise.liftType {
        case .mainLift: true
        case .accessory: false
        case .automatic, nil: automatic(exercise.id, on: program).isMainLift
        }
    }

    /// What Automatic works out to for the exercise `id`, and the program that decides it: `program` when it holds
    /// the exercise, else none (a main lift when any of the app's programs has it as one). Edit exercise's line.
    public func automatic(_ id: Exercise.ID, on program: Program?) -> (isMainLift: Bool, decidedBy: Program?) {
        if let program, program.sessions.contains(where: { $0.exercises.contains { $0.exercise.id == id } }) {
            return (program.mainLifts.contains { $0.lift.id == id }, program)
        }
        return (programs.contains { $0.mainLifts.contains { $0.lift.id == id } }, nil)
    }
}
