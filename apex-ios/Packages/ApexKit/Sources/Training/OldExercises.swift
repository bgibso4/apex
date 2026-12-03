import Core
import Foundation

/// Which exercise an old exercise id is (issue 234): one of this build's by `OldIDs.exercises`, else the built-in one
/// of its name, else an exercise the import adds, made from the old library's row, one for each name. Every old id
/// resolves, so no row is left out for its exercise.
struct OldExercises {
    private let library: [String: OldRecords.LibraryExercise]
    /// The built-in exercises by name in lowercase.
    private let builtIn: [String: Exercise.ID]
    private let newID: () -> Exercise.ID
    /// Each exercise made, by its name in lowercase, in the order made.
    private(set) var made: [CarryOver.AddedExercise] = []
    /// What each old id not in `OldIDs.exercises` was found to be.
    private(set) var resolved: [String: Exercise.ID] = [:]

    init(library: [OldRecords.LibraryExercise], programs: [Program], newID: @escaping () -> Exercise.ID) {
        self.library = Dictionary(library.map { ($0.id, $0) }) { first, _ in first }
        builtIn = Dictionary(
            ExerciseCatalog(programs: programs, stored: StoredExercises()).exercises.map {
                ($0.name.lowercased(), $0.id)
            }
        ) { first, _ in first }
        self.newID = newID
    }

    mutating func id(of oldID: String) -> Exercise.ID {
        if let id = OldIDs.exercises[oldID] { return id }
        if let id = resolved[oldID] { return id }
        let id = found(oldID)
        resolved[oldID] = id
        return id
    }

    private mutating func found(_ oldID: String) -> Exercise.ID {
        let fields = Self.fields(of: oldID, in: library[oldID])
        let name = fields.name.lowercased()
        if let id = builtIn[name] { return id }
        if let added = made.first(where: { $0.fields.name.lowercased() == name }) { return added.id }
        let added = CarryOver.AddedExercise(id: newID(), fields: fields)
        made.append(added)
        return added.id
    }

    /// The old library's row as an added exercise; with none, its name from its id ("jump_lunges", "Jump Lunges").
    /// No equipment: the old app kept none. Defaults (issue 234, NEEDS BEN): muscles from `OldIDs.muscles`, the old
    /// type `main` a main lift and `accessory` an accessory, a step of 5 lb unless the old one is 2.5, 5 or 10.
    static func fields(of oldID: String, in row: OldRecords.LibraryExercise?) -> ExerciseFields {
        guard let row, !row.name.allSatisfy(\.isWhitespace) else {
            let name = oldID.split(separator: "_").map(\.capitalized).joined(separator: " ")
            return ExerciseFields(name: name)
        }
        let liftType: LiftType = ["main": .mainLift, "accessory": .accessory][row.type] ?? .automatic
        let step = row.weightIncrement.flatMap { [2.5, 5, 10].contains($0) ? $0 : nil } ?? 5
        return ExerciseFields(
            name: row.name.trimmingCharacters(in: .whitespacesAndNewlines),
            muscles: OldIDs.muscles(row.muscleGroups),
            liftType: liftType,
            progressionStep: step)
    }
}
