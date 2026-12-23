import Core
import Foundation
import GRDB
import Training

/// The tables `exercise`, `exercise_muscle` and `exercise_archive` (migration `v14`), `exercise_edit` and
/// `exercise_edit_muscle` (`v16`): the exercises Ben added, the built-in ones he edited, and the ones he archived,
/// built-in or added (`ExercisesStorage`). An exercise's links are `Store+ExerciseLinks.swift`.
extension Store: ExercisesStorage {
    public func exercises() throws -> StoredExercises {
        try queue.read { database in
            let added = try Self.addedExercises(in: database)
            var archived: [Exercise.ID: Day] = [:]
            for row in try Row.fetchAll(database, sql: "SELECT exercise_id, archived_on FROM exercise_archive") {
                archived[row["exercise_id"]] = try Self.day(row["archived_on"])
            }
            var editedMuscles: [String: Set<Muscle>] = [:]
            for row in try Row.fetchAll(database, sql: "SELECT exercise_id, muscle FROM exercise_edit_muscle") {
                editedMuscles[row["exercise_id"], default: []].insert(try Self.muscle(row["muscle"]))
            }
            var edited: [Exercise.ID: ExerciseFields] = [:]
            for row in try Row.fetchAll(
                database,
                sql: "SELECT exercise_id, name, equipment, lift_type, progression_step, note FROM exercise_edit")
            {
                let id: String = row["exercise_id"]
                edited[id] = ExerciseFields(
                    name: row["name"],
                    muscles: editedMuscles[id] ?? [],
                    equipment: try (row["equipment"] as String?).map(Self.equipment),
                    liftType: try Self.liftType(row["lift_type"]),
                    progressionStep: row["progression_step"],
                    note: row["note"]
                )
            }
            return StoredExercises(added: added, archived: archived, edited: edited)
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
                weight: equipment == .bodyweight ? .none : .whole,
                trains: muscles[id] ?? [],
                equipment: equipment,
                liftType: try liftType(row["lift_type"]),
                progressionStep: row["progression_step"],
                note: row["note"]
            )
        }
    }

    @discardableResult
    public func add(_ exercise: ExerciseFields) throws -> Exercise.ID {
        let id = Stored.id(UUID())
        let changed = Stored.instant(now())
        try write { try Self.insert(exercise, id: id, changed: changed, in: $0) }
        return id
    }

    /// An added exercise and its muscles: what New exercise and the old records import write.
    static func insert(_ exercise: ExerciseFields, id: Exercise.ID, changed: String, in database: Database) throws {
        try database.execute(
            sql: """
                INSERT INTO exercise (id, name, equipment, lift_type, progression_step, note, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
            arguments: [
                id, exercise.name.trimmingCharacters(in: .whitespacesAndNewlines), exercise.equipment?.rawValue,
                exercise.liftType.rawValue, exercise.progressionStep, note(exercise), changed, changed,
            ])
        for muscle in exercise.muscles {
            try database.execute(
                sql: "INSERT INTO exercise_muscle (exercise_id, muscle) VALUES (?, ?)",
                arguments: [id, stored(muscle)])
        }
    }

    public func edit(_ id: Exercise.ID, to fields: ExerciseFields) throws {
        let changed = Stored.instant(now())
        let arguments: StatementArguments = [
            fields.name.trimmingCharacters(in: .whitespacesAndNewlines), fields.equipment?.rawValue,
            fields.liftType.rawValue, fields.progressionStep, Self.note(fields), changed, id,
        ]
        try write { database in
            try database.execute(
                sql: """
                    UPDATE exercise SET name = ?, equipment = ?, lift_type = ?, progression_step = ?, note = ?,
                        updated_at = MAX(?, created_at)
                    WHERE id = ?
                    """,
                arguments: arguments)
            let isAdded = database.changesCount > 0
            let table = isAdded ? "exercise_muscle" : "exercise_edit_muscle"
            if !isAdded {
                try database.execute(
                    sql: """
                        INSERT INTO exercise_edit (name, equipment, lift_type, progression_step, note, created_at,
                            updated_at, exercise_id)
                        VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?6, ?7)
                        ON CONFLICT (exercise_id) DO UPDATE SET name = excluded.name, equipment = excluded.equipment,
                            lift_type = excluded.lift_type, progression_step = excluded.progression_step,
                            note = excluded.note, updated_at = MAX(excluded.updated_at, created_at)
                        """,
                    arguments: arguments)
            }
            try database.execute(sql: "DELETE FROM \(table) WHERE exercise_id = ?", arguments: [id])
            for muscle in fields.muscles {
                try database.execute(
                    sql: "INSERT INTO \(table) (exercise_id, muscle) VALUES (?, ?)",
                    arguments: [id, Self.stored(muscle)])
            }
        }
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

    /// A note of only spaces is none.
    private static func note(_ fields: ExerciseFields) -> String? {
        fields.note.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.flatMap { $0.isEmpty ? nil : $0 }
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
