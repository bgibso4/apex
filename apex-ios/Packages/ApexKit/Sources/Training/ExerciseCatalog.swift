import Core

/// Every exercise the app knows: each exercise the app's programs hold (code), once, and each one Ben added
/// (storage), with the day each archived one was archived (plan 2026-12-02-all-exercises, rules 1, 2 and 7). An
/// archived exercise keeps its history; it is only left out of what lists exercises to pick or browse (`active`).
public struct ExerciseCatalog: Hashable, Sendable {
    /// The built-in exercises in the order the programs first hold them, then the added ones.
    public let exercises: [Exercise]
    private let archived: [Exercise.ID: Day]
    private let mainLifts: Set<Exercise.ID>

    public init(programs: [Program], stored: StoredExercises) {
        let held = programs.flatMap { $0.sessions.flatMap(\.exercises) }
        var seen = Set<Exercise.ID>()
        let builtIn = held.map(\.exercise).filter { seen.insert($0.id).inserted }
        exercises = builtIn + stored.added.filter { seen.insert($0.id).inserted }
        archived = stored.archived
        mainLifts = Set(held.filter { !$0.isAccessory }.map(\.exercise.id))
    }

    /// The exercises not archived.
    public var active: [Exercise] { exercises.filter { archived[$0.id] == nil } }

    /// The day `id` was archived; nil while it is not.
    public func archivedOn(_ id: Exercise.ID) -> Day? { archived[id] }

    /// A main lift: one Ben added as one, or, for a built-in and for Automatic, one a program has as a main lift
    /// (an added one is in no program yet, so Automatic is an accessory).
    public func isMainLift(_ exercise: Exercise) -> Bool {
        switch exercise.liftType {
        case .mainLift: true
        case .accessory: false
        case .automatic, nil: mainLifts.contains(exercise.id)
        }
    }
}
