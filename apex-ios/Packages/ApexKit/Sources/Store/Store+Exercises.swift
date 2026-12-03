import Core
import Foundation
import GRDB
import Training

/// The tables `exercise`, `exercise_muscle` and `exercise_archive` (migration `v14`): the exercises Ben added and
/// the ones he archived, built-in or added (`ExercisesStorage`).
extension Store: ExercisesStorage {
    public func exercises() throws -> StoredExercises {
        try queue.read { database in
            let added = try Self.addedExercises(in: database)
            var archived: [Exercise.ID: Day] = [:]
            for row in try Row.fetchAll(database, sql: "SELECT exercise_id, archived_on FROM exercise_archive") {
                archived[row["exercise_id"]] = try Self.day(row["archived_on"])
            }
            return StoredExercises(added: added, archived: archived)
        }
    }

    /// The exercises Ben added that `condition` picks (all of them by default), with their muscles, by name then
    /// id: All exercises' list, and a workout's changes (`Store+WorkoutChanges.swift`).
    static func addedExercises(
        in database: Database, where condition: String = "1", arguments: StatementArguments = []
    ) throws -> [Exercise] {
        var muscles: [String: Set<Muscle>] = [:]
        for row in try Row.fetchAll(
            database,
            sql: """
                SELECT exercise_id, muscle FROM exercise_muscle
                WHERE exercise_id IN (SELECT id FROM exercise WHERE \(condition))
                """,
            arguments: arguments)
        {
            muscles[row["exercise_id"], default: []].insert(try muscle(row["muscle"]))
        }
        return try Row.fetchAll(
            database,
            sql: """
                SELECT id, name, equipment, lift_type, progression_step, note FROM exercise WHERE \(condition)
                ORDER BY name COLLATE NOCASE, id
                """,
            arguments: arguments
        ).map { row in
            let id: String = row["id"]
            let equipment = try (row["equipment"] as String?).map(Self.equipment)
            return Exercise(
                id: id,
                name: row["name"],
                takesWeight: equipment != .bodyweight,
                trains: muscles[id] ?? [],
                equipment: equipment,
                liftType: try liftType(row["lift_type"]),
                progressionStep: row["progression_step"],
                note: row["note"]
            )
        }
    }

    @discardableResult
    public func add(_ exercise: NewExercise) throws -> Exercise.ID {
        let id = Stored.id(UUID())
        let changed = Stored.instant(now())
        let note = exercise.note.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.flatMap {
            $0.isEmpty ? nil : $0
        }
        try write { database in
            try database.execute(
                sql: """
                    INSERT INTO exercise (id, name, equipment, lift_type, progression_step, note, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                arguments: [
                    id, exercise.name.trimmingCharacters(in: .whitespacesAndNewlines), exercise.equipment?.rawValue,
                    exercise.liftType.rawValue, exercise.progressionStep, note, changed, changed,
                ])
            for muscle in exercise.muscles {
                try database.execute(
                    sql: "INSERT INTO exercise_muscle (exercise_id, muscle) VALUES (?, ?)",
                    arguments: [id, Self.stored(muscle)])
            }
        }
        return id
    }

    public func archive(_ id: Exercise.ID, on day: Day) throws {
        let changed = Stored.instant(now())
        try write { database in
            try database.execute(
                sql: """
                    INSERT INTO exercise_archive (exercise_id, archived_on, created_at, updated_at)
                    VALUES (?, ?, ?, ?) ON CONFLICT (exercise_id) DO NOTHING
                    """,
                arguments: [id, day.iso, changed, changed])
        }
    }

    public func unarchive(_ id: Exercise.ID) throws {
        try write { database in
            try database.execute(sql: "DELETE FROM exercise_archive WHERE exercise_id = ?", arguments: [id])
        }
    }

    /// A muscle as the table writes it: its name in lowercase with hyphens.
    static func stored(_ muscle: Muscle) -> String {
        muscle.rawValue.replacing(/[A-Z]/) { "-" + $0.output.lowercased() }
    }

    private static func muscle(_ text: String) throws -> Muscle {
        guard let muscle = Muscle.allCases.first(where: { stored($0) == text }) else {
            throw StoreError.notAnExerciseValue(text)
        }
        return muscle
    }

    private static func equipment(_ text: String) throws -> Equipment {
        guard let equipment = Equipment(rawValue: text) else { throw StoreError.notAnExerciseValue(text) }
        return equipment
    }

    private static func liftType(_ text: String) throws -> LiftType {
        guard let type = LiftType(rawValue: text) else { throw StoreError.notAnExerciseValue(text) }
        return type
    }
}
